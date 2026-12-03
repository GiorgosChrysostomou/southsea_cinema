import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/repositories/bookings_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

class BasketView extends StatefulWidget {
  final BookingsRepository? bookingsRepository;
  final AuthRepository? authRepository;

  const BasketView({
    super.key,
    this.bookingsRepository,
    this.authRepository,
  });

  @override
  State<BasketView> createState() => _BasketViewState();
}

class _BasketViewState extends State<BasketView> {
  late final BookingsRepository _bookingsRepository;
  late final AuthRepository _authRepository;
  StreamSubscription<User?>? _authSubscription;

  User? _user;
  List<Booking> _bookings = [];
  bool _isLoadingBookings = false;
  String? _bookingsError;
  int _bookingsLoadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _bookingsRepository = widget.bookingsRepository ?? BookingsRepository();
    _authRepository = widget.authRepository ?? AuthRepository();
    _authSubscription = _authRepository.authStateChanges.listen(
      _handleAuthStateChanged,
      onError: _handleAuthStateError,
    );
    final User? currentUser = _authRepository.currentUser;
    if (currentUser != null) {
      _handleAuthStateChanged(currentUser);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  void _handleAuthStateChanged(User? user) {
    final int generation = ++_bookingsLoadGeneration;
    if (_user != null && user == null) {
      basketRepository.clearBasket();
    }

    setState(() {
      _user = user;
      _bookings = [];
      _bookingsError = null;
      _isLoadingBookings = user != null;
    });

    if (user != null) {
      unawaited(_loadBookings(user, generation));
    }
  }

  void _handleAuthStateError(Object error, StackTrace stackTrace) {
    if (!mounted) return;
    setState(() {
      _isLoadingBookings = false;
      _bookingsError = 'Could not load bookings: $error';
    });
  }

  Future<void> _loadBookings(User user, int generation) async {
    try {
      final List<Booking> bookings =
          await _bookingsRepository.getBookings(user.uid);
      if (!mounted ||
          generation != _bookingsLoadGeneration ||
          _user?.uid != user.uid) {
        return;
      }

      setState(() {
        _bookings = bookings;
        _bookingsError = null;
        _isLoadingBookings = false;
      });
    } catch (error) {
      if (!mounted ||
          generation != _bookingsLoadGeneration ||
          _user?.uid != user.uid) {
        return;
      }

      setState(() {
        _bookingsError = 'Could not load bookings: $error';
        _isLoadingBookings = false;
      });
    }
  }

  Future<void> _checkout() async {
    final User? user = _user;
    final List<BasketItem> items = basketRepository.items;
    if (user == null || items.isEmpty) return;

    final Booking booking = Booking(
      total: basketRepository.total,
      date: DateTime.now(),
      items: items
          .map(
            (BasketItem item) => BookingItem(
              movieTitle: item.movie.title,
              quantity: item.quantity,
              unitPrice: item.movie.ticketPrice,
            ),
          )
          .toList(),
    );

    late final Booking savedBooking;
    try {
      savedBooking = await _bookingsRepository.saveBooking(user.uid, booking);
    } catch (error) {
      if (!mounted || _user?.uid != user.uid) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save booking: $error')),
      );
      return;
    }

    if (!mounted || _user?.uid != user.uid) return;

    basketRepository.clearBasket();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booking ${savedBooking.bookingNumber} confirmed'),
      ),
    );

    final int generation = ++_bookingsLoadGeneration;
    setState(() {
      _isLoadingBookings = true;
    });
    await _loadBookings(user, generation);
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _formatDate(DateTime date) {
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} '
        '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
  }

  String _bookingItemsSummary(Booking booking) {
    if (booking.items.isEmpty) return 'No item details available';

    return booking.items
        .map(
          (BookingItem item) => '${item.movieTitle}: ${item.quantity} x '
              '£${item.unitPrice.toStringAsFixed(2)} each = '
              '£${item.lineTotal.toStringAsFixed(2)}',
        )
        .join('\n');
  }

  List<Widget> _buildBasket(List<BasketItem> items, ColorScheme colors) {
    return [
      Text(
        'Your Tickets',
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 16),
      for (final BasketItem item in items)
        Card(
          color: colors.surface,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text(
              item.movie.title,
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(
              '${item.quantity} ticket(s) x '
              '${item.movie.formattedPrice}\n'
              'Total: £${item.totalPrice.toStringAsFixed(2)}',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            trailing: IconButton(
              key: Key('delete-${item.movie.id}'),
              icon: const Icon(Icons.delete, color: cinemaBrand),
              onPressed: () {
                setState(() {
                  basketRepository.removeTicket(
                    item.movie,
                    quantity: item.quantity,
                  );
                });
              },
            ),
          ),
        ),
      Divider(color: colors.outlineVariant),
      Text(
        'Total: £${basketRepository.total.toStringAsFixed(2)}',
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        label: 'CLEAR BASKET',
        onPressed: () {
          setState(basketRepository.clearBasket);
        },
      ),
      const SizedBox(height: 12),
      if (_user == null) ...[
        const Text('Log in to book tickets'),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'LOG IN',
          onPressed: () => Navigator.pushNamed(context, '/auth'),
        ),
      ] else
        PrimaryButton(
          label: 'CHECKOUT',
          onPressed: _checkout,
        ),
    ];
  }

  List<Widget> _buildPastBookings(ColorScheme colors) {
    final List<Widget> widgets = [
      Text(
        'Past Bookings',
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 16),
    ];

    if (_isLoadingBookings) {
      widgets.add(const Center(child: CircularProgressIndicator()));
    } else if (_bookingsError != null) {
      widgets.add(
        Text(
          _bookingsError!,
          style: TextStyle(color: colors.onSurface, fontSize: 16),
        ),
      );
    } else if (_bookings.isEmpty) {
      widgets.add(
        Text(
          'You have no past bookings yet',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 16),
        ),
      );
    } else {
      for (final Booking booking in _bookings) {
        widgets.add(
          Card(
            color: colors.surface,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text(
                'Booking ${booking.bookingNumber}',
                style: TextStyle(
                  color: colors.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${_bookingItemsSummary(booking)}\n'
                'Total: ${booking.formattedTotal} - '
                '${_formatDate(booking.date)}',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
          ),
        );
      }
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final List<BasketItem> items = basketRepository.items;
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('My Basket')),
      drawer: NavDrawer(authRepository: _authRepository),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Your basket is empty',
                  style: TextStyle(color: colors.onSurface, fontSize: 18),
                ),
              ),
            )
          else
            ..._buildBasket(items, colors),
          if (_user != null) ...[
            const SizedBox(height: 24),
            Divider(color: colors.outlineVariant),
            const SizedBox(height: 16),
            ..._buildPastBookings(colors),
          ],
        ],
      ),
    );
  }
}
