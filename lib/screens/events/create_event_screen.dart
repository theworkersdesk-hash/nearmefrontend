import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/theme.dart';
import '../../providers/event_provider.dart';
import '../../providers/providers.dart';
import '../../services/maps_service.dart';
import '../../widgets/events/premium_plans_sheet.dart';
import '../../widgets/maps/location_picker.dart';
import '../../models/app_config_model.dart';
import '../../providers/config_provider.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

const _visibilityTiers = <({int metres, String label})>[
  (metres: 2000, label: '2 km'),
  (metres: 5000, label: '5 km'),
  (metres: 10000, label: '10 km'),
  (metres: 25000, label: '25 km'),
  (metres: 50000, label: '50 km'),
];
const _freeMaxVisibilityM = 25000;
const _freeTicketCap = 50;

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _address = TextEditingController();
  final _link = TextEditingController();
  final _tickets = TextEditingController();
  final _price = TextEditingController();

  double? _lat;
  double? _lng;

  bool _online = false;
  bool _isPaid = false;
  String _category = _offlineCategories.first;
  DateTime? _eventDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int _visibilityM = 5000;

  String? _bannerUrl;
  bool _bannerUploading = false;
  final _picker = ImagePicker();

  int _currentStep = 0;
  static const _totalSteps = 6;

  // Compiled fallbacks, used only until /api/config resolves (or on a first
  // launch with no network). Categories are admin-managed; see migration 018.
  static const _offlineCategories = [
    'marathon', 'yoga', 'kirtan', 'meetup', 'workshop',
    'sports', 'hiking', 'volunteering', 'food_fest', 'art',
  ];
  static const _onlineCategories = [
    'gaming', 'music_jam', 'movie_watch', 'quiz', 'book_club',
    'coding', 'meditation', 'language_exchange', 'debate', 'webinar',
  ];

  /// Categories for the current mode, from admin config.
  ///
  /// `metadata.mode` groups each category as online or offline. A category with
  /// no mode set shows in both, so an admin adding one without metadata is
  /// still usable rather than invisible.
  List<ConfigOption> get _categoryOptions {
    final all = ref.watch(appConfig).eventCategories;
    if (all.isNotEmpty) {
      final wanted = _online ? 'online' : 'offline';
      final filtered = all
          .where((o) => o.metadata['mode'] == null || o.metadata['mode'] == wanted)
          .toList(growable: false);
      if (filtered.isNotEmpty) return filtered;
    }
    return [
      for (final c in (_online ? _onlineCategories : _offlineCategories))
        ConfigOption(value: c, label: c.replaceAll('_', ' ')),
    ];
  }

  @override
  void dispose() {
    for (final c in [_title, _desc, _address, _link, _tickets, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isPremium =>
      ref.read(eventQuotaProvider).asData?.value.isPremium ?? false;

  Future<void> _pickBanner() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() => _bannerUploading = true);
    try {
      final url = await ref.read(eventServiceProvider).uploadBanner(picked.path);
      if (!mounted) return;
      setState(() {
        _bannerUrl = url;
        _bannerUploading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _bannerUploading = false);
      _snack('Could not upload the banner. Try again.');
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _eventDate ?? now.add(const Duration(days: 1)),
    );
    if (date != null && mounted) {
      setState(() => _eventDate = date);
    }
  }

  Future<void> _pickStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 20, minute: 0),
    );
    if (time != null && mounted) setState(() => _startTime = time);
  }

  Future<void> _pickEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _endTime ?? const TimeOfDay(hour: 23, minute: 0),
    );
    if (time != null && mounted) setState(() => _endTime = time);
  }

  Future<void> _onVisibilityTap(int metres) async {
    if (metres > _freeMaxVisibilityM && !_isPremium) {
      final upgraded = await showPremiumPlansSheet(context,
          reason: '${metres ~/ 1000} km visibility is a premium feature.');
      if (!upgraded) return;
    }
    setState(() => _visibilityM = metres);
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        if (_title.text.trim().length < 3) {
          _snack('Event name needs at least 3 characters');
          return false;
        }
        if (_desc.text.trim().length < 10) {
          _snack('Description needs at least 10 characters');
          return false;
        }
        return true;
      case 1:
        if (_eventDate == null) {
          _snack('Pick an event date');
          return false;
        }
        if (_startTime == null) {
          _snack('Pick a start time');
          return false;
        }
        return true;
      case 2:
        if (_online) {
          if (_link.text.trim().isEmpty) {
            _snack('Online events need a meeting link');
            return false;
          }
        } else {
          if (_lat == null || _lng == null) {
            _snack('Pick the event location on the map');
            return false;
          }
          if (_address.text.trim().isEmpty) {
            _snack('Add an address for the event');
            return false;
          }
        }
        return true;
      case 3:
        return true;
      case 4:
        return true;
      default:
        return true;
    }
  }

  void _nextStep() {
    if (!_validateCurrentStep()) return;
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _submit() async {
    final date = _eventDate!;
    final st = _startTime ?? const TimeOfDay(hour: 20, minute: 0);
    final eventDateTime = DateTime(date.year, date.month, date.day, st.hour, st.minute);

    final tickets = _tickets.text.isNotEmpty ? int.tryParse(_tickets.text) : null;
    if (tickets != null && tickets < 1) return _snack('Tickets must be at least 1');
    if (tickets != null && tickets > _freeTicketCap && !_isPremium) {
      final upgraded = await showPremiumPlansSheet(context,
          reason: 'Free hosting is limited to $_freeTicketCap tickets.');
      if (!upgraded || !mounted) return;
    }

    final body = <String, dynamic>{
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      'mode': _online ? 'online' : 'offline',
      'category': _category,
      'eventDate': eventDateTime.toUtc().toIso8601String(),
      'isPaid': _isPaid,
      if (_isPaid) 'price': int.tryParse(_price.text) ?? 0,
      if (tickets != null) 'maxParticipants': tickets,
      if (_bannerUrl != null) 'coverImageUrl': _bannerUrl,
      if (_online) 'meetingLink': _link.text.trim(),
      if (!_online) ...{
        'latitude': _lat,
        'longitude': _lng,
        'address': _address.text.trim(),
        'visibilityRadiusM': _visibilityM,
      },
    };

    final ok = await ref.read(eventsProvider.notifier).createEvent(body);
    if (!mounted) return;
    if (ok) {
      ref.invalidate(eventQuotaProvider);
      ref.invalidate(eventStatsProvider);
      ref.invalidate(joinedEventsProvider('upcoming'));
      Navigator.of(context).pop(true);
    } else {
      _snack(ref.read(eventsProvider).error ?? 'Could not create event');
    }
  }

  void _onLocationPicked(GeoPoint p) {
    setState(() {
      _lat = p.lat;
      _lng = p.lng;
      if (p.formattedAddress != null && p.formattedAddress!.isNotEmpty) {
        _address.text = p.formattedAddress!;
      }
    });
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String _formatTime(TimeOfDay? t) {
    if (t == null) return '--:--';
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'Select date';
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(eventsProvider.select((s) => s.isLoading));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                child: Form(
                  key: _formKey,
                  child: _buildStepContent(),
                ),
              ),
            ),
            _buildBottomButton(loading),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _prevStep,
                child: const Icon(Icons.arrow_back, size: 20, color: AppColors.onSurface),
              ),
              const Expanded(
                child: Text(
                  'Create Event',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Step ${_currentStep + 1}/$_totalSteps',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(_totalSteps, (i) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i < _totalSteps - 1 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i <= _currentStep ? AppColors.primary : AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(bool loading) {
    final isLastStep = _currentStep == _totalSteps - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: loading ? null : (isLastStep ? _submit : _nextStep),
          child: loading
              ? const SizedBox(
                  height: 20, width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(isLastStep ? 'Publish Event' : 'Next'),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _stepDetails();
      case 1:
        return _stepDateTime();
      case 2:
        return _stepLocation();
      case 3:
        return _stepTickets();
      case 4:
        return _stepVisibility();
      case 5:
        return _stepReview();
      default:
        return const SizedBox.shrink();
    }
  }

  // Step 1: Event Details
  Widget _stepDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bannerPicker(),
        const SizedBox(height: 20),
        _fieldLabel('Event Name', required: true, counter: '${_title.text.length}/30'),
        const SizedBox(height: 8),
        _styledTextField(
          controller: _title,
          hint: 'Enter event name',
          maxLength: 30,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        _fieldLabel('Description', required: true, counter: '${_desc.text.length}/150'),
        const SizedBox(height: 8),
        _styledTextField(
          controller: _desc,
          hint: "What's it about? (Short description)",
          maxLines: 4,
          maxLength: 150,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        _fieldLabel('Category'),
        const SizedBox(height: 8),
        _styledDropdown(),
      ],
    );
  }

  // Step 2: Date & Time
  Widget _stepDateTime() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Date'),
        const SizedBox(height: 8),
        _tappableField(
          onTap: _pickDate,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _eventDate != null ? _formatDate(_eventDate) : 'Select date',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: _eventDate != null ? AppColors.onSurface : AppColors.mutedText,
                  ),
                ),
              ),
              const Icon(Icons.calendar_today, size: 18, color: AppColors.primary),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('Start Time'),
                  const SizedBox(height: 8),
                  _tappableField(
                    onTap: _pickStartTime,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _formatTime(_startTime),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              color: _startTime != null ? AppColors.onSurface : AppColors.mutedText,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.onSurface),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel('End Time'),
                  const SizedBox(height: 8),
                  _tappableField(
                    onTap: _pickEndTime,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _formatTime(_endTime),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              color: _endTime != null ? AppColors.onSurface : AppColors.mutedText,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.onSurface),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Step 3: Location
  Widget _stepLocation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _modeSelector(),
        const SizedBox(height: 20),
        if (_online) ...[
          _fieldLabel('Meeting Link', required: true),
          const SizedBox(height: 8),
          _styledTextField(
            controller: _link,
            hint: 'https://…',
            keyboardType: TextInputType.url,
          ),
        ] else ...[
          LocationPicker(
            initial: (_lat != null && _lng != null)
                ? GeoPoint(lat: _lat!, lng: _lng!)
                : null,
            onChanged: _onLocationPicked,
          ),
          const SizedBox(height: 16),
          _fieldLabel('Address', required: true),
          const SizedBox(height: 8),
          _styledTextField(
            controller: _address,
            hint: 'Venue name or address details',
          ),
        ],
      ],
    );
  }

  // Step 4: Tickets & Type
  Widget _stepTickets() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Event Type'),
        const SizedBox(height: 12),
        Row(
          children: [
            _typeChip('Free', !_isPaid, () => setState(() => _isPaid = false)),
            const SizedBox(width: 12),
            _typeChip('Paid', _isPaid, () => setState(() => _isPaid = true)),
          ],
        ),
        if (_isPaid) ...[
          const SizedBox(height: 20),
          _fieldLabel('Price (₹)', required: true),
          const SizedBox(height: 8),
          _styledTextField(
            controller: _price,
            hint: 'Enter price',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
        ],
        const SizedBox(height: 20),
        _fieldLabel('No. of Tickets'),
        const SizedBox(height: 8),
        _styledTextField(
          controller: _tickets,
          hint: _isPremium ? 'Unlimited on premium' : 'Up to $_freeTicketCap on free',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      ],
    );
  }

  // Step 5: Visibility
  Widget _stepVisibility() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Set Visibility'),
        const SizedBox(height: 4),
        const Text(
          'How far away people can discover your event',
          style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final tier in _visibilityTiers)
              _visibilityChip(tier.metres, tier.label),
          ],
        ),
      ],
    );
  }

  // Step 6: Review
  Widget _stepReview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_bannerUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(_bannerUrl!, height: 180, width: double.infinity, fit: BoxFit.cover),
          ),
        if (_bannerUrl != null) const SizedBox(height: 16),
        Text(
          _title.text.isEmpty ? 'Untitled Event' : _title.text,
          style: const TextStyle(
            fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _reviewChip(_category.replaceAll('_', ' ')),
            _reviewChip(_isPaid ? 'Paid' : 'Free Event'),
          ],
        ),
        const SizedBox(height: 16),
        _reviewRow(Icons.calendar_today, _formatDate(_eventDate),
            _startTime != null ? '${_formatTime(_startTime)} – ${_formatTime(_endTime)}' : null),
        const SizedBox(height: 12),
        if (!_online)
          _reviewRow(Icons.location_on_outlined, _address.text.isNotEmpty ? _address.text : 'No location set',
              'Up to ${_visibilityM ~/ 1000} km visibility'),
        if (_online)
          _reviewRow(Icons.link, _link.text.isNotEmpty ? _link.text : 'No link set', null),
        const SizedBox(height: 12),
        if (_tickets.text.isNotEmpty)
          _reviewRow(Icons.confirmation_number_outlined, '${_tickets.text} Tickets',
              _isPaid ? '₹${_price.text}' : 'Free Event'),
      ],
    );
  }

  // --- Shared Widgets ---

  Widget _bannerPicker() {
    return GestureDetector(
      onTap: _bannerUploading ? null : _pickBanner,
      child: Container(
        height: 140,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.tertiary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.secondary, style: BorderStyle.none),
          image: _bannerUrl != null
              ? DecorationImage(image: NetworkImage(_bannerUrl!), fit: BoxFit.cover)
              : null,
        ),
        child: _bannerUploading
            ? const Center(child: CircularProgressIndicator())
            : _bannerUrl != null
                ? null
                : Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.secondary, width: 1.5),
                    ),
                    child: CustomPaint(
                      painter: _DashedBorderPainter(),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('+', style: TextStyle(fontSize: 28, color: AppColors.primary)),
                          SizedBox(height: 4),
                          Text('Upload Banner',
                            style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                          SizedBox(height: 2),
                          Text('JPG, PNG up to 10MB',
                            style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText)),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _fieldLabel(String label, {bool required = false, String? counter}) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
        if (required)
          const Text(' *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.error)),
        const Spacer(),
        if (counter != null)
          Text(counter, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: AppColors.mutedText)),
      ],
    );
  }

  Widget _styledTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.mutedText),
      ),
    );
  }

  Widget _styledDropdown() {
    final options = _categoryOptions;
    // DropdownButtonFormField asserts that `value` is among `items`. An admin
    // can remove or deactivate the category this form defaulted to, so fall
    // back to showing the hint rather than tripping that assert.
    final selected = options.any((o) => o.value == _category) ? _category : null;
    return DropdownButtonFormField<String>(
      value: selected,
      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.onSurface),
      decoration: const InputDecoration(hintText: 'Select category'),
      items: options
          .map((o) => DropdownMenuItem(value: o.value, child: Text(o.label)))
          .toList(),
      onChanged: (v) => setState(() => _category = v ?? _category),
    );
  }

  Widget _tappableField({required VoidCallback onTap, required Widget child}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
    );
  }

  Widget _modeSelector() {
    return Row(
      children: [
        _typeChip('Offline', !_online, () => setState(() {
          _online = false;
          _category = _categoryOptions.first.value;
        })),
        const SizedBox(width: 12),
        _typeChip('Online', _online, () => setState(() {
          _online = true;
          _category = _categoryOptions.first.value;
        })),
      ],
    );
  }

  Widget _typeChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.background,
            border: Border.all(color: selected ? AppColors.primary : AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _visibilityChip(int metres, String label) {
    final premiumOnly = metres > _freeMaxVisibilityM;
    final locked = premiumOnly && !_isPremium;
    final selected = _visibilityM == metres;
    return GestureDetector(
      onTap: () => _onVisibilityTap(metres),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.background,
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (locked)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.lock, size: 14, color: AppColors.mutedText),
              ),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reviewChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText)),
    );
  }

  Widget _reviewRow(IconData icon, String title, String? subtitle) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.tertiary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
              if (subtitle != null)
                Text(subtitle, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText)),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.secondary
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(20)));
    const dashWidth = 8.0;
    const dashSpace = 5.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end.toDouble()), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
