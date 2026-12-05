import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/wedding_info.dart';
import '../providers/wedding_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class OnboardingSetupScreen extends StatefulWidget {
  const OnboardingSetupScreen({super.key});

  @override
  State<OnboardingSetupScreen> createState() => _OnboardingSetupScreenState();
}

class _OnboardingSetupScreenState extends State<OnboardingSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _groomController = TextEditingController();
  final _brideController = TextEditingController();
  final _locationController = TextEditingController();
  final _budgetController = TextEditingController(text: '100.000.000');
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 180));
  WeddingThemePalette _selectedTheme = WeddingThemePalette.roseGold;
  bool _useTemplateData = true;
  bool _isSaving = false;

  static const List<Map<String, dynamic>> _budgetPresets = [
    {'label': '50 Jt', 'value': 50000000},
    {'label': '100 Jt', 'value': 100000000},
    {'label': '150 Jt', 'value': 150000000},
    {'label': '250 Jt', 'value': 250000000},
  ];

  @override
  void initState() {
    super.initState();
    final provider = context.read<WeddingProvider>();
    _selectedTheme = provider.currentTheme;
  }

  @override
  void dispose() {
    _groomController.dispose();
    _brideController.dispose();
    _locationController.dispose();
    _budgetController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: _selectedTheme.primary,
              onPrimary: Colors.white,
              onSurface: AppTheme.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final totalBudget = Formatters.parseCurrency(
      _budgetController.text,
      fallback: 100000000.0,
    );

    final info = WeddingInfo(
      groomName: _groomController.text.trim(),
      brideName: _brideController.text.trim(),
      weddingDate: _selectedDate,
      weddingLocation: _locationController.text.trim(),
      totalBudget: totalBudget,
      notes: _notesController.text.trim(),
    );

    final provider = context.read<WeddingProvider>();
    await provider.completeInitialSetup(
      info: info,
      theme: _selectedTheme,
      useTemplateData: _useTemplateData,
    );

    if (mounted) {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _selectedTheme;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hero Welcome Banner
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [palette.primary, palette.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: palette.primary.withOpacity(0.26),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.favorite_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Selamat Datang di TemanNikah',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Lengkapi data master pernikahan Anda terlebih dahulu. Panduan checklist persiapan & susunan acara akan otomatis disiapkan agar langsung ada gambaran.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: Colors.white.withOpacity(0.92),
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 1: Data Mempelai
                    _buildSectionCard(
                      palette: palette,
                      icon: Icons.people_alt_rounded,
                      title: '1. Data Calon Mempelai',
                      children: [
                        TextFormField(
                          controller: _groomController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Nama Mempelai Pria *',
                            hintText: 'Input nama calon suami',
                            prefixIcon: Icon(Icons.person, color: palette.primary),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Nama mempelai pria wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _brideController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Nama Mempelai Wanita *',
                            hintText: 'Input nama calon istri',
                            prefixIcon:
                                Icon(Icons.person_outline, color: palette.primary),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Nama mempelai wanita wajib diisi';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Section 2: Tanggal & Lokasi Acara
                    _buildSectionCard(
                      palette: palette,
                      icon: Icons.event_available_rounded,
                      title: '2. Rencana Waktu & Lokasi',
                      children: [
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.cardBorder),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today_rounded,
                                    color: palette.primary, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tanggal Pernikahan (Hari H)',
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                      Text(
                                        Formatters.date(_selectedDate),
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.edit_calendar_rounded,
                                    color: palette.primary, size: 20),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _locationController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: 'Lokasi / Kota / Venue *',
                            hintText: 'Contoh: Balai Kartini, Jakarta',
                            prefixIcon:
                                Icon(Icons.location_on, color: palette.primary),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Lokasi atau kota pernikahan wajib diisi';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Section 3: Anggaran & Konsep
                    _buildSectionCard(
                      palette: palette,
                      icon: Icons.account_balance_wallet_rounded,
                      title: '3. Target Anggaran & Konsep',
                      children: [
                        TextFormField(
                          controller: _budgetController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            ThousandsSeparatorInputFormatter(),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Total Anggaran Pernikahan (Rp) *',
                            hintText: '100.000.000',
                            prefixIcon: Icon(Icons.payments_outlined,
                                color: palette.primary),
                          ),
                          validator: (v) {
                            final parsed = Formatters.parseCurrency(v ?? '');
                            if (parsed <= 0) {
                              return 'Masukkan nominal anggaran yang valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: _budgetPresets.map((preset) {
                            final val = preset['value'] as int;
                            final formattedVal = Formatters.thousands(val);
                            final isPicked =
                                _budgetController.text == formattedVal;
                            return ChoiceChip(
                              label: Text(preset['label'] as String),
                              selected: isPicked,
                              selectedColor: palette.primaryLight,
                              labelStyle: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isPicked
                                    ? palette.primaryDark
                                    : AppTheme.textMuted,
                              ),
                              side: BorderSide(
                                color: isPicked
                                    ? palette.primary
                                    : AppTheme.cardBorder,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _budgetController.text = formattedVal;
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: 'Konsep / Catatan Tambahan (Opsional)',
                            hintText:
                                'Contoh: Adat Jawa Modern, Intimate 300 pax',
                            prefixIcon: Icon(Icons.auto_awesome_outlined,
                                color: palette.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Section 4: Tema Warna & Data Awal
                    _buildSectionCard(
                      palette: palette,
                      icon: Icons.palette_outlined,
                      title: '4. Tema Warna & Data Awal',
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: WeddingThemePalette.allThemes.map((t) {
                            final selected = t.id == _selectedTheme.id;
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() => _selectedTheme = t);
                                context.read<WeddingProvider>().setTheme(t);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: selected ? t.primaryLight : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? t.primary
                                        : AppTheme.cardBorder,
                                    width: selected ? 1.6 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: t.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      t.name.split(' & ').first,
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: selected
                                            ? t.primaryDark
                                            : AppTheme.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          decoration: BoxDecoration(
                            color: palette.primaryLight.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.primary.withOpacity(0.3),
                            ),
                          ),
                          child: SwitchListTile(
                            value: _useTemplateData,
                            activeColor: palette.primary,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            title: Text(
                              'Sertakan Contoh Anggaran, Tamu & Vendor',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark,
                              ),
                            ),
                            subtitle: Text(
                              _useTemplateData
                                  ? 'Anggaran, tamu, & vendor terisi contoh data. Panduan Checklist & Susunan Acara selalu otomatis terisi.'
                                  : 'Anggaran, tamu, & vendor mulai kosong. Panduan Checklist & Susunan Acara tetap otomatis terisi.',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: AppTheme.textMuted,
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _useTemplateData = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Submit Button
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        'Simpan & Mulai Rencanakan Pernikahan',
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required WeddingThemePalette palette,
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: palette.primary, size: 19),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}
