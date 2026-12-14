/// Ready-made starting text for the home service form, chosen by category.
/// Everything here is only a suggestion: the provider can edit all of it.
class ServiceTemplate {
  const ServiceTemplate({
    required this.servicesOffered,
    required this.description,
    required this.serviceChips,
    required this.chargeSuggestions,
  });

  final String servicesOffered;
  final String description;
  final List<String> serviceChips;
  final List<int> chargeSuggestions;
}

class ServiceTemplates {
  const ServiceTemplates._();

  /// Pick a template from the category name. Categories are created by admins,
  /// so names are matched loosely and anything unknown gets a generic template.
  static ServiceTemplate of(String categoryName) {
    final key = categoryName.toLowerCase().trim();
    bool has(List<String> needles) => needles.any(key.contains);

    if (has(const ['electric'])) return _electrician;
    if (has(const ['plumb'])) return _plumber;
    if (has(const ['carpent', 'woodwork', 'furniture'])) return _carpenter;
    if (has(const ['paint'])) return _painter;
    if (has(const ['clean', 'housekeep'])) return _cleaning;
    if (has(const ['mov', 'packers', 'shift'])) return _mover;
    if (has(const [
      'appliance',
      'air cond',
      'ac ',
      'fridge',
      'refrigerat',
      'washing machine',
    ])) {
      return _appliance;
    }
    if (has(const ['mechanic', 'car repair', 'bike repair'])) return _mechanic;
    if (has(const ['garden', 'landscap'])) return _gardener;
    if (has(const ['pest'])) return _pestControl;
    if (has(const ['mason', 'construct', 'cement'])) return _mason;
    if (has(const ['weld'])) return _welder;
    if (has(const ['tailor', 'stitch'])) return _tailor;
    if (has(const ['beaut', 'salon', 'parlour', 'parlor', 'makeup'])) {
      return _beautician;
    }
    if (has(const ['security', 'guard'])) return _security;
    if (has(const [
      'technician',
      'internet',
      'computer',
      'cctv',
      'network',
      'printer',
    ])) {
      return _technician;
    }
    return _generic(categoryName);
  }

  static const _electrician = ServiceTemplate(
    servicesOffered:
        'House wiring, fan and light installation, switch and socket repair, '
        'MCB and fuse repair, fault finding',
    serviceChips: [
      'House wiring',
      'Fan installation',
      'Light fitting',
      'Switch & socket repair',
      'MCB & fuse repair',
      'Fault finding',
    ],
    description:
        'I handle electrical work for homes and small shops — new wiring, fan '
        'and light installation, switch and socket repairs, and fault finding. '
        'I bring my own basic tools and explain the issue before starting. '
        'Call or message me to book a visit.',
    chargeSuggestions: [300, 500, 800, 1200],
  );

  static const _plumber = ServiceTemplate(
    servicesOffered:
        'Tap and pipe repair, water tank cleaning, bathroom fitting, drain '
        'cleaning, leak repair',
    serviceChips: [
      'Tap repair',
      'Pipe fitting',
      'Leak repair',
      'Drain cleaning',
      'Bathroom fitting',
      'Water tank cleaning',
    ],
    description:
        'I do plumbing repairs and fittings for homes and small businesses — '
        'leaking taps, blocked drains, pipe replacement, and bathroom fittings. '
        'I check the problem first and tell you the cost before starting. '
        'Call or message me to arrange a visit.',
    chargeSuggestions: [300, 500, 800, 1500],
  );

  static const _carpenter = ServiceTemplate(
    servicesOffered:
        'Furniture repair, door and window repair, wardrobe fitting, bed '
        'assembly, kitchen cabinet work, custom woodwork',
    serviceChips: [
      'Furniture repair',
      'Door & window repair',
      'Wardrobe fitting',
      'Bed assembly',
      'Kitchen cabinet work',
      'Custom woodwork',
    ],
    description:
        'I do carpentry work for homes — furniture repair, doors and windows, '
        'wardrobes, beds, and small custom woodwork. I can visit to measure and '
        'give you a clear price before starting. Call or message me to discuss '
        'your work.',
    chargeSuggestions: [500, 800, 1200, 2000],
  );

  static const _painter = ServiceTemplate(
    servicesOffered:
        'Interior painting, exterior painting, wall putty, wood polishing, '
        'wallpaper fitting, touch-up work',
    serviceChips: [
      'Interior painting',
      'Exterior painting',
      'Wall putty',
      'Wood polishing',
      'Wallpaper fitting',
      'Touch-up work',
    ],
    description:
        'I paint homes, flats, and small offices — interior and exterior walls, '
        'putty work, wood polishing, and touch-ups. I cover furniture and floors '
        'before starting and finish on the agreed date. Call or message me for '
        'an estimate.',
    chargeSuggestions: [500, 1000, 1500, 2500],
  );

  static const _cleaning = ServiceTemplate(
    servicesOffered:
        'Home deep cleaning, kitchen cleaning, bathroom cleaning, sofa '
        'cleaning, carpet cleaning, move-in cleaning',
    serviceChips: [
      'Home deep cleaning',
      'Kitchen cleaning',
      'Bathroom cleaning',
      'Sofa cleaning',
      'Carpet cleaning',
      'Move-in cleaning',
    ],
    description:
        'I provide home and office cleaning — deep cleaning, kitchens, '
        'bathrooms, sofas, carpets, and move-in or move-out cleaning. I bring '
        'basic cleaning supplies and work around your schedule. Call or message '
        'me to book a time.',
    chargeSuggestions: [1000, 1500, 2500, 4000],
  );

  static const _mover = ServiceTemplate(
    servicesOffered:
        'House shifting, office shifting, packing, loading and unloading, '
        'furniture moving',
    serviceChips: [
      'House shifting',
      'Office shifting',
      'Packing',
      'Loading & unloading',
      'Furniture moving',
    ],
    description:
        'I help with shifting homes and small offices — packing, loading, '
        'unloading, and furniture moving. I handle your items carefully and '
        'confirm the timing before the move. Call or message me with your moving '
        'date and location.',
    chargeSuggestions: [1500, 2500, 4000, 6000],
  );

  static const _appliance = ServiceTemplate(
    servicesOffered:
        'AC service, refrigerator repair, washing machine repair, microwave '
        'repair, fan repair, water heater repair',
    serviceChips: [
      'AC service',
      'Refrigerator repair',
      'Washing machine repair',
      'Microwave repair',
      'Fan repair',
      'Water heater repair',
    ],
    description:
        'I repair and service household appliances — air conditioners, '
        'refrigerators, washing machines, microwaves, fans, and water heaters. '
        'I check the appliance first and explain what needs fixing before '
        'starting. Call or message me to book a visit.',
    chargeSuggestions: [500, 800, 1200, 2000],
  );

  static const _mechanic = ServiceTemplate(
    servicesOffered:
        'Bike servicing, car servicing, brake repair, battery check, tyre '
        'repair, engine check',
    serviceChips: [
      'Bike servicing',
      'Car servicing',
      'Brake repair',
      'Battery check',
      'Tyre repair',
      'Engine check',
    ],
    description:
        'I service and repair bikes and cars — general servicing, brakes, '
        'batteries, tyres, and small engine checks. I explain what needs work '
        'before starting and keep you updated on the cost. Call or message me to '
        'book.',
    chargeSuggestions: [500, 800, 1500, 2500],
  );

  static const _gardener = ServiceTemplate(
    servicesOffered:
        'Garden cleaning, plant trimming, lawn mowing, planting, watering '
        'service, tree pruning',
    serviceChips: [
      'Garden cleaning',
      'Plant trimming',
      'Lawn mowing',
      'Planting',
      'Watering service',
      'Tree pruning',
    ],
    description:
        'I take care of gardens and outdoor spaces — cleaning, trimming, lawn '
        'mowing, planting, and regular watering. I can visit weekly or one time, '
        'depending on what you need. Call or message me to discuss.',
    chargeSuggestions: [500, 800, 1200, 2000],
  );

  static const _pestControl = ServiceTemplate(
    servicesOffered:
        'General pest control, cockroach control, mosquito control, termite '
        'treatment, rodent control, bed bug treatment',
    serviceChips: [
      'General pest control',
      'Cockroach control',
      'Mosquito control',
      'Termite treatment',
      'Rodent control',
      'Bed bug treatment',
    ],
    description: 'I provide pest control for homes and offices — cockroaches, '
        'mosquitoes, termites, rodents, and bed bugs. I inspect the area first '
        'and explain the treatment and safety steps. Call or message me to book '
        'a visit.',
    chargeSuggestions: [1500, 2500, 3500, 5000],
  );

  static const _mason = ServiceTemplate(
    servicesOffered:
        'Brick work, plastering, tile fitting, concrete work, wall repair, '
        'flooring',
    serviceChips: [
      'Brick work',
      'Plastering',
      'Tile fitting',
      'Concrete work',
      'Wall repair',
      'Flooring',
    ],
    description: 'I do masonry work for homes and small projects — brick work, '
        'plastering, tile fitting, concrete work, wall repairs, and flooring. I '
        'can visit to check the site and give you a clear estimate. Call or '
        'message me to discuss.',
    chargeSuggestions: [1000, 1500, 2500, 4000],
  );

  static const _welder = ServiceTemplate(
    servicesOffered:
        'Gate and railing work, window grill, metal door repair, steel '
        'fabrication, welding repair, stair railing',
    serviceChips: [
      'Gate & railing work',
      'Window grill',
      'Metal door repair',
      'Steel fabrication',
      'Welding repair',
      'Stair railing',
    ],
    description:
        'I do welding and metal work — gates, railings, window grills, metal '
        'doors, steel fabrication, and repairs. I can visit to measure and '
        'confirm the price before starting. Call or message me with your '
        'requirement.',
    chargeSuggestions: [800, 1200, 2000, 3500],
  );

  static const _tailor = ServiceTemplate(
    servicesOffered:
        'Blouse stitching, dress alteration, pant and shirt stitching, curtain '
        'stitching, uniform stitching, repair work',
    serviceChips: [
      'Blouse stitching',
      'Dress alteration',
      'Pant & shirt stitching',
      'Curtain stitching',
      'Uniform stitching',
      'Repair work',
    ],
    description:
        'I do tailoring and alterations — blouse and dress stitching, pant and '
        'shirt fitting, curtains, uniforms, and small repairs. I can take '
        'measurements at my shop or arrange a pickup. Call or message me to '
        'discuss your design and timeline.',
    chargeSuggestions: [300, 500, 800, 1200],
  );

  static const _beautician = ServiceTemplate(
    servicesOffered:
        'Bridal makeup, party makeup, facial, haircut, waxing, manicure and '
        'pedicure',
    serviceChips: [
      'Bridal makeup',
      'Party makeup',
      'Facial',
      'Haircut',
      'Waxing',
      'Manicure & pedicure',
    ],
    description:
        'I offer beauty services at home or at my salon — bridal and party '
        'makeup, facials, haircuts, waxing, and manicure or pedicure. I use '
        'clean tools and confirm the appointment time in advance. Call or '
        'message me to book.',
    chargeSuggestions: [500, 800, 1500, 3000],
  );

  static const _security = ServiceTemplate(
    servicesOffered:
        'Security guard, night guard, event security, CCTV monitoring, gate '
        'duty, patrolling',
    serviceChips: [
      'Security guard',
      'Night guard',
      'Event security',
      'CCTV monitoring',
      'Gate duty',
      'Patrolling',
    ],
    description:
        'I provide security services for homes, events, and small businesses — '
        'guards, night duty, event security, gate duty, and patrolling. I '
        'confirm the timing and number of guards before the booking. Call or '
        'message me to discuss your requirement.',
    chargeSuggestions: [1000, 1500, 2500, 4000],
  );

  static const _technician = ServiceTemplate(
    servicesOffered:
        'Computer repair, laptop repair, CCTV installation, network setup, '
        'printer repair, software installation',
    serviceChips: [
      'Computer repair',
      'Laptop repair',
      'CCTV installation',
      'Network setup',
      'Printer repair',
      'Software installation',
    ],
    description:
        'I handle computer and technical work — laptop and desktop repair, CCTV '
        'installation, network setup, printers, and software installation. I '
        'diagnose the problem first and tell you the cost before starting. Call '
        'or message me to book a visit.',
    chargeSuggestions: [500, 800, 1500, 2500],
  );

  static ServiceTemplate _generic(String categoryName) {
    final name = categoryName.trim().toLowerCase();
    final work = name.isEmpty ? 'service' : name;
    return ServiceTemplate(
      servicesOffered:
          'General $work work, repairs, installation, maintenance, on-site visit',
      serviceChips: const [
        'General work',
        'Repair',
        'Installation',
        'Maintenance',
        'On-site visit',
      ],
      description:
          'I provide $work services for homes and small businesses in the area. '
          'Tell me what you need and I will confirm the scope, timing, and price '
          'before starting. Call or message me to discuss your requirement.',
      chargeSuggestions: const [500, 800, 1200, 2000],
    );
  }
}
