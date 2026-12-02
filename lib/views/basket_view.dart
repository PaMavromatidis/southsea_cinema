import 'package:material_ui/material_ui.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';

class BasketView extends StatefulWidget {
  const BasketView({super.key});

  @override
  State<BasketView> createState() {
    return _BasketViewState();
  }
}

class _BasketViewState extends State<BasketView> {
  final BasketRepository basketRepository = BasketRepository();
  final Map<BasketItem, int> selectedQuantities = {};

  String _confirmationMessage = '';
  List<Booking> _bookings = [];
  Map<int, List<BookingItem>> _bookingItemsById = {};
  bool _loading = true;
  String _errorMessage = '';
  bool _isBuying = false;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  void _updateOrder() {
    if (_isBuying) {
      return;
    }
    setState(() {
      selectedQuantities.forEach((item, quantity) {
        basketRepository.updateQuantity(item, quantity);
      });

      selectedQuantities.clear();
    });
  }

  String _formatDate(DateTime now) {
    final String day = now.day.toString().padLeft(2, '0');
    final String month = now.month.toString().padLeft(2, '0');
    final String hour = now.hour.toString().padLeft(2, '0');
    final String minute = now.minute.toString().padLeft(2, '0');

    return '$day/$month/${now.year} $hour:$minute';
  }

  Future<void> _buyTickets() async {
    if (_isBuying || basketRepository.basketItems.isEmpty) {
      return;
    }

    setState(() {
      _isBuying = true;
      _confirmationMessage = '';
    });

    final List<BasketItem> purchaseItems =
        List<BasketItem>.unmodifiable(basketRepository.basketItems);
    final String summary = purchaseItems
        .map((item) => '${item.quantity} x ${item.movie.title}')
        .join(', ');

    final double total = basketRepository.totalDue;
    final String date = _formatDate(DateTime.now());

    try {
      final int bookingNumber =
          await CinemaDatabase.instance.getNextBookingNumber();

      final Booking booking = Booking(
        bookingNumber: bookingNumber,
        summary: summary,
        total: total,
        date: date,
      );

      await CinemaDatabase.instance.saveBookingWithItems(
        booking,
        (int bookingId) => purchaseItems.map(
          (item) => BookingItem(
            bookingId: bookingId,
            movieId: item.movie.id,
            movieTitle: item.movie.title,
            screeningTime: item.movie.screeningTime,
            unitPrice: item.movie.ticketPrice,
            quantity: item.quantity,
          ),
        ),
      );

      basketRepository.clearBasket();
      selectedQuantities.clear();

      if (!mounted) {
        return;
      }

      setState(() {
        _confirmationMessage = 'Thank you! Your tickets have been purchased. '
            'Booking number: $bookingNumber';
      });
      await _loadBookings();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save booking. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBuying = false;
        });
      }
    }
  }

  Future<void> _loadBookings() async {
    try {
      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      final Map<int, List<BookingItem>> bookingItemsById = {};

      for (final Booking booking in bookings) {
        final int? bookingId = booking.id;
        if (bookingId != null) {
          bookingItemsById[bookingId] =
              await CinemaDatabase.instance.getBookingItems(bookingId);
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _bookings = bookings;
        _bookingItemsById = bookingItemsById;
        _loading = false;
        _errorMessage = '';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _loading = false;
        _errorMessage = 'Unable to load bookings.';
      });
    }
  }

  Widget _buildBookingHistory() {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Text(_errorMessage);
    }

    if (_bookings.isEmpty) {
      return const Text('No previous bookings.');
    }

    return Column(
      children: _bookings.map((booking) {
        final int? bookingId = booking.id;
        final List<BookingItem> bookingItems = bookingId == null
            ? const <BookingItem>[]
            : _bookingItemsById[bookingId] ?? const <BookingItem>[];

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Booking #${booking.bookingNumber}',
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('£${booking.total.toStringAsFixed(2)}'),
                  ],
                ),
                const SizedBox(height: 8),
                if (bookingItems.isEmpty)
                  Text(booking.summary)
                else
                  ...bookingItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.movieTitle,
                            style: TextStyle(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Screening time: ${item.screeningTime}',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Quantity: ${item.quantity}',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Unit price: £${item.unitPrice.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            'Line total: £${item.lineTotal.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Text(
                  booking.date,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final basketItems = basketRepository.basketItems;
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final Color deleteIconColor = theme.brightness == Brightness.dark
        ? Colors.redAccent
        : colorScheme.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Basket'),
      ),
      drawer: const NavDrawer(),
      body: Column(
        children: [
          Expanded(
            child: basketItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Your basket is empty',
                          style: TextStyle(fontSize: 20),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _confirmationMessage,
                          style: TextStyle(
                            color: colorScheme.tertiary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          itemCount: basketItems.length,
                          itemBuilder: (context, index) {
                            final item = basketItems[index];
                            return ListTile(
                              title: Text(
                                item.movie.title,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 15,
                                children: [
                                  Text(
                                    'Tickets: ',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 16,
                                    ),
                                  ),
                                  DropdownButton<int>(
                                    value: selectedQuantities[item] ??
                                        item.quantity,
                                    dropdownColor:
                                        theme.brightness == Brightness.dark
                                            ? Colors.grey[850]
                                            : colorScheme.surface,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                    ),
                                    items: [1, 2, 3, 4, 5].map((quantity) {
                                      return DropdownMenuItem<int>(
                                        value: quantity,
                                        child: Text(
                                          '$quantity',
                                          style: TextStyle(
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: _isBuying
                                        ? null
                                        : (int? value) {
                                            if (value != null) {
                                              setState(() {
                                                selectedQuantities[item] =
                                                    value;
                                              });
                                            }
                                          },
                                  ),
                                  Text(
                                    '£${item.totalPrice.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                key: Key('delete_${item.movie.id}'),
                                icon: const Icon(
                                  Icons.delete,
                                  size: 28,
                                ),
                                color: deleteIconColor,
                                onPressed: _isBuying
                                    ? null
                                    : () {
                                        setState(() {
                                          basketRepository
                                              .removeFromBasket(item);
                                        });
                                      },
                              ),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Column(
                              children: [
                                Text(
                                  'Ticket Subtotal: £${basketRepository.totalPrice.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Service Charge: £${basketRepository.serviceCharge.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Total Due: £${basketRepository.totalDue.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                PrimaryButton(
                                  label: 'UPDATE ORDER',
                                  onPressed: _updateOrder,
                                ),
                                PrimaryButton(
                                  label: 'BUY TICKETS',
                                  onPressed: _buyTickets,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          Divider(color: colorScheme.outlineVariant),
          const Text(
            'Booking History',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(10),
              child: _buildBookingHistory(),
            ),
          ),
        ],
      ),
    );
  }
}
