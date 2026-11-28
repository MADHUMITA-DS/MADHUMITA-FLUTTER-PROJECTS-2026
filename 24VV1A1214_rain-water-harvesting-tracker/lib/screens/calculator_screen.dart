import 'package:flutter/material.dart';
import '../models/calculation_record.dart';
import '../models/roof_type.dart';
import '../services/calculator_service.dart';
import '../services/history_service.dart';
import '../widgets/roof_type_selector.dart';

class CalculatorScreen extends StatefulWidget {
  final VoidCallback? onSaved;

  const CalculatorScreen({super.key, this.onSaved});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _rainfallController = TextEditingController();
  final TextEditingController _roofAreaController = TextEditingController();
  final TextEditingController _labelController = TextEditingController();

  RoofType _selectedRoofType = RoofType.metalSheet;
  AreaUnit _areaUnit = AreaUnit.squareMeters;
  RainfallUnit _rainfallUnit = RainfallUnit.millimeters;

  double _harvestedLitres = 0.0;
  double _recommendedTankLitres = 0.0;
  bool _hasCalculated = false;

  @override
  void initState() {
    super.initState();
    _rainfallController.text = '50';
    _roofAreaController.text = '120';
    _calculate();
  }

  void _calculate() {
    final rainfallVal = double.tryParse(_rainfallController.text.trim()) ?? 0.0;
    final roofAreaVal = double.tryParse(_roofAreaController.text.trim()) ?? 0.0;

    if (rainfallVal > 0 && roofAreaVal > 0) {
      final litres = CalculatorService.calculateYieldLitres(
        roofArea: roofAreaVal,
        rainfall: rainfallVal,
        roofType: _selectedRoofType,
        areaUnit: _areaUnit,
        rainfallUnit: _rainfallUnit,
      );

      final tankSize = CalculatorService.estimateRecommendedTankLitres(litres);

      setState(() {
        _harvestedLitres = litres;
        _recommendedTankLitres = tankSize;
        _hasCalculated = true;
      });
    } else {
      setState(() {
        _harvestedLitres = 0.0;
        _recommendedTankLitres = 0.0;
        _hasCalculated = false;
      });
    }
  }

  void _saveCalculation() {
    if (_harvestedLitres <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please calculate a valid water yield first.'),
        ),
      );
      return;
    }

    final rainfallVal = double.tryParse(_rainfallController.text.trim()) ?? 0.0;
    final roofAreaVal = double.tryParse(_roofAreaController.text.trim()) ?? 0.0;

    final areaInSqm = _areaUnit == AreaUnit.squareFeet
        ? CalculatorService.sqftToSqm(roofAreaVal)
        : roofAreaVal;

    final rainfallInMm = _rainfallUnit == RainfallUnit.inches
        ? CalculatorService.inchesToMm(rainfallVal)
        : rainfallVal;

    final record = CalculationRecord(
      id: 'calc-${DateTime.now().millisecondsSinceEpoch}',
      timestamp: DateTime.now(),
      rainfallMm: rainfallInMm,
      roofAreaSqm: areaInSqm,
      roofType: _selectedRoofType,
      runoffCoefficient: _selectedRoofType.runoffCoefficient,
      waterHarvestedLitres: _harvestedLitres,
      recommendedTankLitres: _recommendedTankLitres,
      label: _labelController.text.trim().isNotEmpty
          ? _labelController.text.trim()
          : null,
    );

    HistoryService.instance.addRecord(record);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text('Calculation saved to History!'),
          ],
        ),
        backgroundColor: Colors.teal.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (widget.onSaved != null) {
      widget.onSaved!();
    }
  }

  void _resetForm() {
    _rainfallController.clear();
    _roofAreaController.clear();
    _labelController.clear();
    setState(() {
      _harvestedLitres = 0.0;
      _recommendedTankLitres = 0.0;
      _hasCalculated = false;
    });
  }

  @override
  void dispose() {
    _rainfallController.dispose();
    _roofAreaController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gallons = CalculatorService.litresToGallons(_harvestedLitres);
    final savings = CalculatorService.estimateCostSavings(_harvestedLitres);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rainwater Calculator'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset form',
            onPressed: _resetForm,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title & Description
              Text(
                'Harvest Potential Calculator',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Enter rainfall and catchment area to calculate how much water you can harvest.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),

              // Catchment Area Input
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Roof / Catchment Area',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SegmentedButton<AreaUnit>(
                    segments: const [
                      ButtonSegment(
                        value: AreaUnit.squareMeters,
                        label: Text('m²'),
                      ),
                      ButtonSegment(
                        value: AreaUnit.squareFeet,
                        label: Text('sq ft'),
                      ),
                    ],
                    selected: {_areaUnit},
                    onSelectionChanged: (Set<AreaUnit> selected) {
                      setState(() {
                        _areaUnit = selected.first;
                        _calculate();
                      });
                    },
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('roof_area_field'),
                controller: _roofAreaController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: _areaUnit == AreaUnit.squareMeters
                      ? 'e.g. 120'
                      : 'e.g. 1300',
                  suffixText: _areaUnit == AreaUnit.squareMeters
                      ? 'm²'
                      : 'sq ft',
                  prefixIcon: const Icon(Icons.roofing_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (_) => _calculate(),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter roof area';
                  }
                  final numVal = double.tryParse(val.trim());
                  if (numVal == null || numVal <= 0) {
                    return 'Please enter a valid positive number';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 18),

              // Rainfall Input
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Rainfall Amount',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SegmentedButton<RainfallUnit>(
                    segments: const [
                      ButtonSegment(
                        value: RainfallUnit.millimeters,
                        label: Text('mm'),
                      ),
                      ButtonSegment(
                        value: RainfallUnit.inches,
                        label: Text('in'),
                      ),
                    ],
                    selected: {_rainfallUnit},
                    onSelectionChanged: (Set<RainfallUnit> selected) {
                      setState(() {
                        _rainfallUnit = selected.first;
                        _calculate();
                      });
                    },
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('rainfall_field'),
                controller: _rainfallController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: _rainfallUnit == RainfallUnit.millimeters
                      ? 'e.g. 50'
                      : 'e.g. 2.0',
                  suffixText: _rainfallUnit == RainfallUnit.millimeters
                      ? 'mm'
                      : 'inches',
                  prefixIcon: const Icon(Icons.cloud_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (_) => _calculate(),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter rainfall amount';
                  }
                  final numVal = double.tryParse(val.trim());
                  if (numVal == null || numVal <= 0) {
                    return 'Please enter a valid positive number';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // Roof Material Selector
              RoofTypeSelector(
                selectedRoofType: _selectedRoofType,
                onSelected: (type) {
                  setState(() {
                    _selectedRoofType = type;
                    _calculate();
                  });
                },
              ),

              const SizedBox(height: 18),

              // Optional Label / Description
              TextFormField(
                key: const Key('label_field'),
                controller: _labelController,
                decoration: InputDecoration(
                  labelText: 'Site / Calculation Label (Optional)',
                  hintText: 'e.g. Main House Roof, Workshop, Villa',
                  prefixIcon: const Icon(Icons.bookmark_border),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Calculation Result Container
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade700, Colors.teal.shade600],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(Icons.water_drop, size: 48, color: Colors.white),
                    const SizedBox(height: 8),
                    const Text(
                      'Estimated Harvest Yield',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_harvestedLitres.toStringAsFixed(1)} Liters',
                      key: const Key('harvested_result_text'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      '≈ ${gallons.toStringAsFixed(1)} US Gallons',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const Divider(color: Colors.white24, height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _ResultMetric(
                          icon: Icons.storage,
                          title: 'Rec. Tank Size',
                          value:
                              '${_recommendedTankLitres.toStringAsFixed(0)} L',
                        ),
                        Container(width: 1, height: 36, color: Colors.white24),
                        _ResultMetric(
                          icon: Icons.attach_money,
                          title: 'Est. Value',
                          value: '\$${savings.toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        key: const Key('save_history_button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _hasCalculated ? _saveCalculation : null,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text(
                          'Save to History',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultMetric extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _ResultMetric({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 4),
            Text(
              title,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
