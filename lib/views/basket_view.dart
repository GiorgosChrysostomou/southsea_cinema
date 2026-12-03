import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

class BasketView extends StatefulWidget {
  final CinemaDatabase? database;
  final AuthRepository? authRepository;

  const BasketView({super.key, this.database, this.authRepository});

  @override
  State<BasketView> createState() => _BasketViewState();
}

class _BasketViewState extends State<BasketView> {
  late final CinemaDatabase _database;

  List<Booking> _bookings = [];
  bool _isLoadingBookings = true;
  String? _bookingsError;

  @override
  void initState() {
    super.initState();
    _database = widget.database ?? cinemaDatabase;
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final List<Booking> bookings = await _database.getAllBookings();

      if (!mounted) return;

      setState(() {
        _bookings = bookings;
        _bookingsError = null;
        _isLoadingBookings = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _bookingsError = 'Could not load bookings';
        _isLoadingBookings = false;
      });
    }
  }

  Future<void> _checkout() async {
    final List<BasketItem> items = basketRepository.items;
    if (items.isEmpty) return;

    final String summary = items
        .map((item) => '${item.quantity} x ${item.movie.title}')
        .join(', ');
    final double total = basketRepository.total;
    final List<BookingItem> bookingItems = items
        .map(
          (item) => BookingItem(
            movieTitle: item.movie.title,
            quantity: item.quantity,
            unitPrice: item.movie.ticketPrice,
          ),
        )
        .toList();

    String bookingNumber;
    try {
      bookingNumber = await _database.getNextBookingNumber();
      await _database.saveBooking(
        Booking(
          bookingNumber: bookingNumber,
          summary: summary,
          total: total,
          date: DateTime.now(),
          items: bookingItems,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save booking'),
        ),
      );
      return;
    }

    basketRepository.clearBasket();

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booking $bookingNumber confirmed'),
      ),
    );

    await _loadBookings();
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  String _formatDate(DateTime date) {
    return '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year} '
        '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
  }

  String _bookingItemsSummary(Booking booking) {
    if (booking.items.isEmpty) return booking.summary;

    return booking.items
        .map(
          (item) => '${item.movieTitle}: ${item.quantity} x '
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
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
            ),
            trailing: IconButton(
              key: Key('delete-${item.movie.id}'),
              icon: const Icon(
                Icons.delete,
                color: cinemaBrand,
              ),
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
          setState(() {
            basketRepository.clearBasket();
          });
        },
      ),
      const SizedBox(height: 12),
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
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                ),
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
      appBar: AppBar(
        title: const Text('My Basket'),
      ),
      drawer: NavDrawer(authRepository: widget.authRepository),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Your basket is empty',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 18,
                  ),
                ),
              ),
            )
          else
            ..._buildBasket(items, colors),
          const SizedBox(height: 24),
          Divider(color: colors.outlineVariant),
          const SizedBox(height: 16),
          ..._buildPastBookings(colors),
        ],
      ),
    );
  }
}
