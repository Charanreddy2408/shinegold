import '../../models/enums.dart';
import '../../models/user.dart';

/// A made-up farmer for mock mode, written as the JSON the server is asked to
/// send, so the same reading code is used for both.
class MockFarmerSeed {
  MockFarmerSeed._();

  static const password = '246810';

  static const user = User(
    id: 'farmer-1',
    employeeId: 'SG104233',
    name: 'Boya Narasimhulu',
    role: UserRole.farmer,
    mobile: '9848012345',
  );

  static String _ago(int days) =>
      DateTime.now().subtract(Duration(days: days)).toUtc().toIso8601String();

  static final account = {
    'executive': {'name': 'Rahul Sharma', 'mobile_number': '9876543210'},
    'office_mobile_number': '9123456789',
    'farms': [
      {
        'id': 'farm-n1',
        'name': 'Canal side farm',
        'crop': 'Jackfruit',
        'total_acres': 3.5,
        'place': 'Kadiri, Sri Sathya Sai',
        'harvest_date': _ago(-23),
        'photo_url': null,
        'boundary_geojson': {
          'type': 'Polygon',
          'coordinates': [
            [
              [78.1590, 14.1120],
              [78.1612, 14.1127],
              [78.1619, 14.1112],
              [78.1611, 14.1098],
              [78.1592, 14.1101],
              [78.1590, 14.1120],
            ],
          ],
        },
      },
      {
        'id': 'farm-n2',
        'name': 'Hill farm',
        'crop': 'Jackfruit',
        'total_acres': 1.75,
        'place': 'Kadiri, Sri Sathya Sai',
        'harvest_date': null,
        'photo_url': null,
        'boundary_geojson': null,
      },
    ],
  };

  static const products = [
    {
      'id': 'p1',
      'name': 'Neem oil',
      'category': 'bio_pesticide',
      'pack': '1 litre',
      'price_paise': 64000,
      'about': 'Keeps sucking insects such as aphids and whitefly away.',
      'how_to_use': 'Mix 5 ml in 1 litre of water. Spray in the evening.',
    },
    {
      'id': 'p2',
      'name': 'Vermicompost',
      'category': 'fertilizer',
      'pack': '50 kg bag',
      'price_paise': 45000,
      'about': 'Earthworm compost that keeps the soil loose and moist.',
      'how_to_use': 'Spread 2 bags around each row, then water it in.',
    },
    {
      'id': 'p3',
      'name': 'Trichoderma powder',
      'category': 'bio_pesticide',
      'pack': '1 kg',
      'price_paise': 27550,
      'about': 'Protects roots from wilt and rot.',
    },
    {
      'id': 'p4',
      'name': 'Neem cake',
      'category': 'fertilizer',
      'pack': '40 kg bag',
      'price_paise': 118000,
    },
    {
      'id': 'p5',
      'name': 'Seaweed liquid',
      'category': 'fertilizer',
      'pack': '500 ml',
      'price_paise': 38000,
      'is_available': false,
    },
  ];

  static final orders = [
    {
      'id': 'o2',
      'number': 'SG-1042',
      'placed_at': _ago(6),
      'status': 'placed',
      'items': [
        {
          'product_name': 'Vermicompost',
          'pack': '50 kg bag',
          'quantity': 12,
          'total_paise': 540000,
        },
        {
          'product_name': 'Neem oil',
          'pack': '1 litre',
          'quantity': 3,
          'total_paise': 192000,
        },
      ],
      'subtotal_paise': 732000,
      'discount_paise': 32000,
      'points_used': 100,
      'points_value_paise': 10000,
      'total_paise': 690000,
      'paid_paise': 100000,
      'invoice_pdf_url': 'https://example.com/invoice-1042.pdf',
    },
    {
      'id': 'o1',
      'number': 'SG-0987',
      'placed_at': _ago(48),
      'status': 'delivered',
      'items': [
        {
          'product_name': 'Neem cake',
          'pack': '40 kg bag',
          'quantity': 10,
          'total_paise': 1180000,
        },
      ],
      'subtotal_paise': 1180000,
      'discount_paise': 0,
      'points_used': 0,
      'points_value_paise': 0,
      'total_paise': 1180000,
      'paid_paise': 1180000,
      'invoice_pdf_url': 'https://example.com/invoice-0987.pdf',
    },
  ];

  static final payments = [
    {
      'id': 'pay3',
      'amount_paise': 200000,
      'status': 'under_review',
      'method': 'bank_deposit',
      'created_at': _ago(1),
      'reference': 'UTR 4367 1190 2281',
    },
    {
      'id': 'pay2',
      'amount_paise': 100000,
      'status': 'paid',
      'method': 'online',
      'created_at': _ago(5),
      'paid_at': _ago(5),
      'reference': 'pay_Nv7Kq2',
    },
    {
      'id': 'pay1',
      'amount_paise': 1180000,
      'status': 'paid',
      'method': 'upi',
      'created_at': _ago(44),
      'paid_at': _ago(43),
      'reference': '412209876541',
    },
  ];

  static final buyback = {
    'rate_per_kg_paise': 4000,
    'sold_kg': 1136.9,
    'earned_paise': 4547600,
    'paid_paise': 3352400,
    'sales': [
      {
        'id': 'b3',
        'sold_on': _ago(4),
        'crop': 'Jackfruit',
        'quantity_kg': 298.8,
        'rate_per_kg_paise': 4000,
        'amount_paise': 1195200,
        'is_paid': false,
        'pickup_id': 'pickup-1044',
      },
      {
        'id': 'b2',
        'sold_on': _ago(9),
        'crop': 'Jackfruit',
        'quantity_kg': 435.6,
        'rate_per_kg_paise': 4000,
        'amount_paise': 1742400,
        'is_paid': true,
        'pickup_id': 'pickup-1043',
      },
      {
        'id': 'b1',
        'sold_on': _ago(62),
        'crop': 'Jackfruit',
        'quantity_kg': 402.5,
        'rate_per_kg_paise': 4000,
        'amount_paise': 1610000,
        'is_paid': true,
      },
    ],
    'payouts': [
      {
        'id': 'po2',
        'amount_paise': 1742400,
        'paid_at': _ago(7),
        'reference': 'NEFT 88213004',
      },
      {
        'id': 'po1',
        'amount_paise': 1610000,
        'paid_at': _ago(55),
        'reference': 'NEFT 87109226',
      },
    ],
  };

  static final points = {
    'balance': 250,
    'value_paise': 25000,
    'entries': [
      {
        'id': 'pt3',
        'created_at': _ago(6),
        'points': -100,
        'reason': 'used_on_order',
        'detail': 'SG-1042',
      },
      {
        'id': 'pt2',
        'created_at': _ago(20),
        'points': 200,
        'reason': 'referral',
        'detail': 'Gorla Anjinamma',
      },
      {
        'id': 'pt1',
        'created_at': _ago(70),
        'points': 150,
        'reason': 'referral',
        'detail': 'Kuruba Hanumanthappa',
      },
    ],
  };

  static final reports = [
    {
      'id': 'r2',
      'kind': 'soil',
      'taken_on': _ago(12),
      'farm_name': 'Canal side farm',
      'note': 'Nitrogen is low. Add 2 bags of vermicompost to each row '
          'before the next watering.',
      'files': [
        {'url': 'https://example.com/soil-1.jpg', 'kind': 'image'},
        {'url': 'https://example.com/soil-1.pdf', 'kind': 'pdf'},
      ],
    },
    {
      'id': 'r1',
      'kind': 'water',
      'taken_on': _ago(74),
      'farm_name': 'Canal side farm',
      'note': 'The bore water is good for watering.',
      'files': [
        {'url': 'https://example.com/water-1.jpg', 'kind': 'image'},
      ],
    },
  ];

  static final media = [
    {
      'id': 'm1',
      'kind': 'video',
      'url': 'https://www.youtube.com/',
      'title': 'How to spray neem oil',
      'posted_at': _ago(4),
    },
    {
      'id': 'm2',
      'kind': 'photo',
      'url': 'https://example.com/field-day.jpg',
      'title': 'Farmer meeting in Kadiri',
      'posted_at': _ago(11),
    },
    {
      'id': 'm3',
      'kind': 'photo',
      'url': 'https://example.com/harvest.jpg',
      'title': 'First jackfruit harvest of the year',
      'posted_at': _ago(30),
    },
  ];
}
