import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';

class CinemaDatabase {
  static const String _fileName = 'cinema.db';
  static const String bookingTable = 'bookings';
  static const String bookingItemsTable = 'booking_items';
  static const String _numberPrefix = 'SC-';

  final String? _path;
  Database? _database;

  CinemaDatabase({String? path}) : _path = path;

  Future<Database> get database async {
    _database ??= await _open();
    return _database!;
  }

  Future<Database> _open() async {
    final String path = _path ?? join(await getDatabasesPath(), _fileName);

    return openDatabase(
      path,
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $bookingTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bookingNumber TEXT NOT NULL UNIQUE,
        summary TEXT NOT NULL,
        total REAL NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    await _createBookingItemsTable(db);

    for (final Booking booking in sampleBookings) {
      await db.insert(bookingTable, booking.toMap());
    }
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createBookingItemsTable(db);
    }
  }

  Future<void> _createBookingItemsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE $bookingItemsTable (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_id INTEGER NOT NULL,
        movie_title TEXT NOT NULL,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        unit_price REAL NOT NULL CHECK (unit_price >= 0),
        FOREIGN KEY (booking_id) REFERENCES $bookingTable (id) ON DELETE CASCADE
      )
    ''');
  }

  static final List<Booking> sampleBookings = [
    Booking(
      bookingNumber: 'SC-0001',
      summary: '2 x Dracula (1931)',
      total: 15.0,
      date: DateTime(2026, 10, 22, 18, 0),
    ),
    Booking(
      bookingNumber: 'SC-0002',
      summary: '1 x Halloween (1978)',
      total: 7.5,
      date: DateTime(2026, 10, 31, 21, 0),
    ),
    Booking(
      bookingNumber: 'SC-0003',
      summary: '3 x Dracula (1931)',
      total: 22.5,
      date: DateTime(2026, 10, 22, 18, 0),
    ),
  ];

  static String formatBookingNumber(int number) {
    return '$_numberPrefix${number.toString().padLeft(4, '0')}';
  }

  static const String _numberPart = 'CAST(SUBSTR(bookingNumber, 4) AS INTEGER)';

  Future<int> saveBooking(Booking booking) async {
    final Database db = await database;
    return db.transaction<int>((Transaction txn) async {
      final int bookingId = await txn.insert(bookingTable, booking.toMap());

      for (final BookingItem item in booking.items) {
        await txn.insert(
          bookingItemsTable,
          item.toMap(bookingId: bookingId),
        );
      }

      return bookingId;
    });
  }

  Future<List<Booking>> getAllBookings() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      bookingTable,
      orderBy: '$_numberPart DESC',
    );

    final List<Map<String, Object?>> itemRows =
        await db.query(bookingItemsTable);
    final Map<int, List<BookingItem>> itemsByBooking = {};

    for (final Map<String, Object?> itemRow in itemRows) {
      final BookingItem item = BookingItem.fromMap(itemRow);
      final int? bookingId = item.bookingId;
      if (bookingId == null) continue;

      itemsByBooking.putIfAbsent(bookingId, () => []).add(item);
    }

    return rows.map((row) {
      final int? bookingId = row['id'] as int?;
      return Booking.fromMap(
        row,
        items: bookingId == null
            ? const []
            : itemsByBooking[bookingId] ?? const [],
      );
    }).toList();
  }

  Future<String> getNextBookingNumber() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT MAX($_numberPart) AS highest FROM $bookingTable',
    );

    final int highest = (rows.first['highest'] as int?) ?? 0;
    return formatBookingNumber(highest + 1);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}

final CinemaDatabase cinemaDatabase = CinemaDatabase();
