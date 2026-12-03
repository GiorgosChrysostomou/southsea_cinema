import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';

class MovieListing extends StatefulWidget {
  final Movie movie;
  final AuthRepository? authRepository;

  const MovieListing({
    super.key,
    required this.movie,
    this.authRepository,
  });

  @override
  State<MovieListing> createState() => _MovieListingState();
}

class _MovieListingState extends State<MovieListing> {
  int _quantity = 0;
  String _message = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(appTitle),
      ),
      drawer: NavDrawer(authRepository: widget.authRepository),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.movie.title} (${widget.movie.ageRating})',
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(height: 16),
            Image.asset(
              widget.movie.posterPath,
              width: 160,
              height: 240,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 16),
            Text(
              widget.movie.synopsis,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            const Text(
              'Southsea Cinema Room',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            Text(
              '${widget.movie.screeningTime} (${widget.movie.runtime})',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 30),
            const Text(
              'Please note that Discounts / Membership Benefits will be applied once you have selected your tickets',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 10),
            const Text(
              'Select Quantities (up to 5 in total)',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 30),
            const Text(
              'Tickets',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                DropdownButton<int>(
                  value: _quantity,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('0')),
                    DropdownMenuItem(value: 1, child: Text('1')),
                    DropdownMenuItem(value: 2, child: Text('2')),
                    DropdownMenuItem(value: 3, child: Text('3')),
                    DropdownMenuItem(value: 4, child: Text('4')),
                    DropdownMenuItem(value: 5, child: Text('5')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _quantity = value!;
                    });
                  },
                ),
                const SizedBox(width: 12),
                Text('Adult (${widget.movie.formattedPrice})'),
              ],
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'ADD TO ORDER',
              onPressed: () {
                if (_quantity == 0) {
                  setState(() {
                    _message = 'Please select at least one ticket';
                  });
                  return;
                }

                setState(() {
                  basketRepository.addTicket(
                    widget.movie,
                    quantity: _quantity,
                  );

                  _message =
                      'Added $_quantity tickets for ${widget.movie.title}';
                });
              },
            ),
            const SizedBox(height: 16),
            Text(
              _message,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
