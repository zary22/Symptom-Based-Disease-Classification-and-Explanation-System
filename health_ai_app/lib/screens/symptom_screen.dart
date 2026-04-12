import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/api_service.dart';
import 'loading_screen.dart';

class SymptomScreen extends StatefulWidget {
  const SymptomScreen({super.key});

  @override
  // ignore: library_private_types_in_public_api
  State<SymptomScreen> createState() => _SymptomScreenState();
}

class _SymptomScreenState extends State<SymptomScreen> {
  // ── Theme Colors ───────────────────────────────────────────────────────────
  static const Color _primaryNavy = Color(0xFF001B3D);
  static const Color _heroGradientEnd = Color(0xFF000D1E);
  static const Color _aiAccent = Color(0xFF3280F9);
  static const Color _surface = Color(0xFFF8F9FA);
  static const Color _surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color _surfaceContainerLow = Color(0xFFF3F4F5);
  static const Color _surfaceContainerHigh = Color(0xFFE7E8E9);
  static const Color _onSurface = Color(0xFF191C1D);
  static const Color _onSurfaceVariant = Color(0xFF44474E);
  static const Color _onPrimaryContainer = Color(0xFF6185BD);
  static const Color _tertiaryContainer = Color(0xFF001A41);

  // ── State ──────────────────────────────────────────────────────────────────
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  final List<String> _selectedSymptoms = [];
  List<String> _allSymptoms = [];
  List<String> _suggestions = [];
  bool _loadingSymptoms = true;

  static const List<String> _commonSymptoms = [
    "headache",
    "fatigue",
    "cough",
    "fever",
    "nausea",
    "vomiting",
    "dizziness",
    "chest_pain",
    "back_pain",
    "abdominal_pain",
    "breathlessness",
    "joint_pain",
    "skin_rash",
    "itching",
    "diarrhoea",
    "constipation",
    "runny_nose",
    "sweating",
    "loss_of_appetite",
    "anxiety",
  ];

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadSymptoms();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ── Logic ──────────────────────────────────────────────────────────────────
  Future<void> _loadSymptoms() async {
    final list = await ApiService.getSymptoms();
    if (mounted) {
      setState(() {
        _allSymptoms = list;
        _loadingSymptoms = false;
      });
    }
  }

  void _onTextChanged() {
    final query = _controller.text.trim().toLowerCase().replaceAll(' ', '_');
    if (query.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    setState(() {
      _suggestions = _allSymptoms
          .where(
            (s) =>
                s.toLowerCase().contains(query) &&
                !_selectedSymptoms.contains(s),
          )
          .take(6)
          .toList();
    });
  }

  void _addSymptom(String raw) {
    final clean = raw.trim().toLowerCase().replaceAll(' ', '_');
    if (clean.isEmpty || _selectedSymptoms.contains(clean)) return;
    setState(() {
      _selectedSymptoms.add(clean);
      _suggestions = [];
      _controller.clear();
    });
    _focusNode.requestFocus();
  }

  void _removeSymptom(String s) => setState(() => _selectedSymptoms.remove(s));

  void _analyze() {
    if (_selectedSymptoms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Search or select a symptom first.",
            style: GoogleFonts.manrope(fontWeight: FontWeight.w600),
          ),
          backgroundColor: _tertiaryContainer,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoadingScreen(_selectedSymptoms)),
    );
  }

  String _label(String s) => s.replaceAll('_', ' ');

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      body: Stack(
        children: [
          Column(
            children: [
              _header(),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search box overlapping header
                      Transform.translate(
                        offset: const Offset(0, -28),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: _searchBox(),
                        ),
                      ),
                      if (_suggestions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: _suggestionDropdown(),
                        ),
                      
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_suggestions.isEmpty) const SizedBox(height: 12),
                            
                            Row(
                              children: [
                                const Icon(Icons.bolt_rounded, color: _aiAccent, size: 24),
                                const SizedBox(width: 8),
                                _sectionLabel("Quick Select", isBold: true),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _quickChips(),
                            const SizedBox(height: 40),
                            
                            if (_selectedSymptoms.isNotEmpty) ...[
                              Row(
                                children: [
                                  const Icon(Icons.check_circle_outline_rounded, color: _tertiaryContainer, size: 22),
                                  const SizedBox(width: 8),
                                  _sectionLabel("Initial Assessment", isBold: true),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _selectedChips(),
                            ] else
                              _emptyState(),

                            const SizedBox(height: 140), // Padding for bottom button
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Floating bottom button
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _analyzeButton(),
          ),
        ],
      ),
    );
  }

  // ── Inner Widgets ──────────────────────────────────────────────────────────

  Widget _header() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryNavy, _heroGradientEnd],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    "Symptom Analysis",
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Text(
                "How are you\nfeeling?",
                style: GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Identify your symptoms for a clinical-grade analysis powered by empathetic intelligence.",
                style: GoogleFonts.manrope(
                  color: _onPrimaryContainer,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchBox() {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceContainerLowest,
        borderRadius: BorderRadius.circular(48),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 48,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        textInputAction: TextInputAction.done,
        onSubmitted: _addSymptom,
        style: GoogleFonts.manrope(
          fontSize: 16,
          color: _onSurface,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: _loadingSymptoms
              ? "Loading symptoms..."
              : "Search symptoms (e.g. headache...)",
          hintStyle: GoogleFonts.manrope(
            fontSize: 15,
            color: const Color(0xFFC4C6CF), // outline_variant
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 20, right: 12),
            child: Icon(
              Icons.search_rounded,
              color: Color(0xFFD9DADB), // surface_dim
              size: 24,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 40),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.add_circle_rounded,
                    color: _aiAccent,
                  ),
                  onPressed: () => _addSymptom(_controller.text),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
        ),
      ),
    );
  }

  Widget _suggestionDropdown() {
    return Transform.translate(
      offset: const Offset(0, -16),
      child: Container(
        decoration: BoxDecoration(
          color: _surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 32,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: _suggestions.asMap().entries.map((entry) {
              final i = entry.key;
              final s = entry.value;
              return InkWell(
                onTap: () => _addSymptom(s),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    border: i != _suggestions.length - 1
                        ? const Border(
                            bottom: BorderSide(
                              color: _surfaceContainerLow,
                              width: 1,
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.add_rounded,
                        color: _aiAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _label(s),
                          style: GoogleFonts.manrope(
                            fontSize: 15,
                            color: _onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text, {bool isBold = false}) {
    return Text(
      text,
      style: GoogleFonts.manrope(
        fontSize: 18,
        fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
        color: _onSurface,
        letterSpacing: -0.5,
      ),
    );
  }

  Widget _quickChips() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _commonSymptoms.map((s) {
        final sel = _selectedSymptoms.contains(s);
        return GestureDetector(
          onTap: () => sel ? _removeSymptom(s) : _addSymptom(s),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: sel ? _tertiaryContainer : _surfaceContainerLowest,
              borderRadius: BorderRadius.circular(16),
              boxShadow: sel
                  ? [
                      BoxShadow(
                        color: _tertiaryContainer.withOpacity(0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sel)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                Text(
                  _label(s),
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                    color: sel ? Colors.white : _onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: _surfaceContainerLow,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _surfaceContainerHigh.withOpacity(0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.health_and_safety_rounded,
              size: 48,
              color: _onSurfaceVariant.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "No symptoms added yet",
            style: GoogleFonts.manrope(
              color: _onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Search or select from the quick list to begin your clinical analysis.",
            style: GoogleFonts.manrope(
              color: _onSurfaceVariant,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _selectedChips() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04), // Ambient shadow
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "${_selectedSymptoms.length} SELECTED",
                    style: GoogleFonts.manrope(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: _tertiaryContainer,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _selectedSymptoms.clear()),
                    child: Text(
                      "Clear all",
                      style: GoogleFonts.manrope(
                        fontSize: 13,
                        color: _onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _selectedSymptoms.map((s) {
                  return Chip(
                    label: Text(
                      _label(s),
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _tertiaryContainer,
                      ),
                    ),
                    deleteIcon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: _tertiaryContainer,
                    ),
                    onDeleted: () => _removeSymptom(s),
                    backgroundColor: _surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide.none,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              Text(
                "Add more symptoms to generate a more accurate clinical profile.",
                style: GoogleFonts.manrope(
                  fontSize: 14,
                  color: _onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (_selectedSymptoms.length / 4).clamp(0.1, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _aiAccent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _analyzeButton() {
    final hasSymptoms = _selectedSymptoms.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _surface.withOpacity(0.0),
            _surface,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.4],
        ),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          height: 64,
          decoration: BoxDecoration(
            color: hasSymptoms ? _aiAccent : _surfaceContainerHigh,
            borderRadius: BorderRadius.circular(48),
            boxShadow: hasSymptoms
                ? [
                    BoxShadow(
                      color: _aiAccent.withOpacity(0.35),
                      blurRadius: 32,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(48),
              onTap: hasSymptoms ? _analyze : () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "Search or select a symptom first.",
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    backgroundColor: _tertiaryContainer,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    hasSymptoms
                        ? "Analyze ${_selectedSymptoms.length} Symptom${_selectedSymptoms.length > 1 ? 's' : ''}"
                        : "Add Symptoms to Continue",
                    style: GoogleFonts.manrope(
                      color: hasSymptoms ? Colors.white : _onSurfaceVariant,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (hasSymptoms) ...[
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
