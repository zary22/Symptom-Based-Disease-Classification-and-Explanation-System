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
            "Add at least one symptom first.",
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: const Color(0xFFD32F2F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
      backgroundColor: const Color(0xFFF0F4FF),
      body: Column(
        children: [
          _header(),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel("Quick Select"),
                  const SizedBox(height: 10),
                  _quickChips(),
                  const SizedBox(height: 22),
                  _sectionLabel("Search Symptoms"),
                  const SizedBox(height: 10),
                  _searchBox(),
                  if (_suggestions.isNotEmpty) _suggestionDropdown(),
                  const SizedBox(height: 22),
                  if (_selectedSymptoms.isNotEmpty) ...[
                    _sectionLabel(
                      "Added Symptoms (${_selectedSymptoms.length})",
                    ),
                    const SizedBox(height: 10),
                    _selectedChips(),
                  ] else
                    _emptyState(),
                  const SizedBox(height: 110),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _analyzeButton(),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _header() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A1628), Color(0xFF0D3060)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0066FF).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.biotech_rounded,
                          color: Color(0xFF60AFFF),
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "AI Analysis",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF60AFFF),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                "How are you\nfeeling today?",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Select or search your symptoms below",
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Section label ──────────────────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF7A8BB5),
        letterSpacing: 1.0,
      ),
    );
  }

  // ── Quick chips ────────────────────────────────────────────────────────────
  Widget _quickChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _commonSymptoms.map((s) {
        final sel = _selectedSymptoms.contains(s);
        return GestureDetector(
          onTap: () => sel ? _removeSymptom(s) : _addSymptom(s),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: sel ? const Color(0xFF0066FF) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: sel ? const Color(0xFF0066FF) : const Color(0xFFDDE4F5),
              ),
              boxShadow: sel
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0066FF).withOpacity(0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (sel)
                  const Padding(
                    padding: EdgeInsets.only(right: 5),
                    child: Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                  ),
                Text(
                  _label(s),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: sel ? Colors.white : const Color(0xFF2C3E6B),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Search box ─────────────────────────────────────────────────────────────
  Widget _searchBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        textInputAction: TextInputAction.done,
        onSubmitted: _addSymptom,
        style: GoogleFonts.poppins(
          fontSize: 14,
          color: const Color(0xFF1A2340),
        ),
        decoration: InputDecoration(
          hintText: _loadingSymptoms
              ? "Loading symptom list..."
              : "Type a symptom e.g. headache",
          hintStyle: GoogleFonts.poppins(
            fontSize: 13,
            color: const Color(0xFFB0B9D0),
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF0066FF),
            size: 22,
          ),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.add_circle_rounded,
                    color: Color(0xFF0066FF),
                  ),
                  onPressed: () => _addSymptom(_controller.text),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }

  // ── Suggestion dropdown ────────────────────────────────────────────────────
  Widget _suggestionDropdown() {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: _suggestions.asMap().entries.map((entry) {
            final i = entry.key;
            final s = entry.value;
            return InkWell(
              onTap: () => _addSymptom(s),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  border: i != _suggestions.length - 1
                      ? const Border(
                          bottom: BorderSide(
                            color: Color(0xFFF0F4FF),
                            width: 1,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F0FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Color(0xFF0066FF),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _label(s),
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF1A2340),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      s,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: const Color(0xFFB0B9D0),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Selected chips ─────────────────────────────────────────────────────────
  Widget _selectedChips() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${_selectedSymptoms.length} symptom${_selectedSymptoms.length > 1 ? 's' : ''} selected",
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0066FF),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _selectedSymptoms.clear()),
                child: Text(
                  "Clear all",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: const Color(0xFFD32F2F),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedSymptoms.map((s) {
              return Chip(
                label: Text(
                  _label(s),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF0066FF),
                  ),
                ),
                deleteIcon: const Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: Color(0xFF0066FF),
                ),
                onDeleted: () => _removeSymptom(s),
                backgroundColor: const Color(0xFFE8F0FF),
                side: const BorderSide(color: Color(0xFFBDD0FF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Empty state ────────────────────────────────────────────────────────────
  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFDDE4F5),
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          Icon(Icons.touch_app_rounded, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            "No symptoms added yet",
            style: GoogleFonts.poppins(
              color: const Color(0xFFB0B9D0),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Tap a quick chip above or type in the search box",
            style: GoogleFonts.poppins(
              color: const Color(0xFFCDD5E8),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Analyze button ─────────────────────────────────────────────────────────
  Widget _analyzeButton() {
    final hasSymptoms = _selectedSymptoms.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: hasSymptoms ? _analyze : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0066FF),
            disabledBackgroundColor: const Color(0xFFCDD5E8),
            elevation: hasSymptoms ? 4 : 0,
            shadowColor: const Color(0xFF0066FF).withOpacity(0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                hasSymptoms
                    ? Icons.biotech_rounded
                    : Icons.add_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                hasSymptoms
                    ? "Analyze ${_selectedSymptoms.length} Symptom${_selectedSymptoms.length > 1 ? 's' : ''}"
                    : "Add Symptoms to Continue",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
