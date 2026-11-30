import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/adaptive_app_scaffold.dart';
import '../../../core/widgets/app_navigation_drawer.dart';
import '../../../core/widgets/app_svg_icon.dart';
import '../../pricing/data/ingredient_price_storage_service.dart';
import '../data/ingredient_storage_service.dart';
import '../data/receipt_parser_service.dart';
import '../domain/ingredient.dart';
import '../domain/receipt_food_item.dart';
import 'widgets/scan_confidence_badge.dart';
import 'widgets/scanner_shared_widgets.dart';

/// Screen allowing the user to photograph or upload a supermarket receipt
/// to automatically extract food items and populate their pantry (US-3.4).
class ReceiptScannerScreen extends StatefulWidget {
  const ReceiptScannerScreen({
    super.key,
    this.storageService,
    this.priceStorageService,
    this.parserService,
    this.imagePicker,
    this.initialImageBytes,
  });

  final IngredientStorageService? storageService;
  final IngredientPriceStorageService? priceStorageService;
  final ReceiptParserService? parserService;
  final ImagePicker? imagePicker;
  final Uint8List? initialImageBytes;

  static Future<List<Ingredient>?> navigate(
    BuildContext context, {
    IngredientStorageService? storageService,
    IngredientPriceStorageService? priceStorageService,
    ReceiptParserService? parserService,
    ImagePicker? imagePicker,
    Uint8List? initialImageBytes,
  }) {
    return Navigator.of(context).push<List<Ingredient>>(
      MaterialPageRoute(
        builder: (_) => ReceiptScannerScreen(
          storageService: storageService,
          priceStorageService: priceStorageService,
          parserService: parserService,
          imagePicker: imagePicker,
          initialImageBytes: initialImageBytes,
        ),
      ),
    );
  }

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen> {
  late final IngredientStorageService _storageService;
  late final IngredientPriceStorageService _priceStorageService;
  late final ReceiptParserService _parserService;
  late final ImagePicker _imagePicker;

  Uint8List? _imageBytes;
  bool _isLoading = false;
  String? _errorMessage;
  String? _supermarket;
  double? _totalFacturaGtq;
  double? _totalAlimentosGtq;
  List<ReceiptFoodItem> _items = [];

  @override
  void initState() {
    super.initState();
    _storageService = widget.storageService ?? IngredientStorageService();
    _priceStorageService =
        widget.priceStorageService ?? IngredientPriceStorageService();
    _parserService = widget.parserService ?? ReceiptParserService();
    _imagePicker = widget.imagePicker ?? ImagePicker();

    if (widget.initialImageBytes != null &&
        widget.initialImageBytes!.isNotEmpty) {
      _processImage(widget.initialImageBytes!);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      await _processImage(bytes);
    } catch (_) {
      setState(() {
        _errorMessage =
            'No se pudo acceder a la cámara o galería. Puedes reintentar o usar el ingreso manual.';
      });
    }
  }

  Future<void> _loadSamplePhoto(String assetPath) async {
    try {
      final byteData = await rootBundle.load(assetPath);
      final bytes = byteData.buffer.asUint8List();
      await _processImage(bytes);
    } catch (_) {
      setState(() {
        _errorMessage = 'No se pudo cargar la imagen de prueba del recibo.';
      });
    }
  }

  int _confidenceRank(String confidence) {
    switch (confidence.trim().toLowerCase()) {
      case 'high':
        return 0;
      case 'medium':
        return 1;
      case 'low':
        return 2;
      default:
        return 1;
    }
  }

  List<ReceiptFoodItem> _sortItemsByConfidence(List<ReceiptFoodItem> items) {
    final indexed = items.asMap().entries.toList();
    indexed.sort((a, b) {
      final diff = _confidenceRank(a.value.confidence)
          .compareTo(_confidenceRank(b.value.confidence));
      if (diff != 0) return diff;
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  Future<void> _processImage(Uint8List bytes) async {
    setState(() {
      _imageBytes = bytes;
      _isLoading = true;
      _errorMessage = null;
      _items = [];
      _supermarket = null;
      _totalFacturaGtq = null;
      _totalAlimentosGtq = null;
    });

    final result = await _parserService.parseReceipt(bytes);

    if (!mounted) return;

    if (result.success) {
      setState(() {
        _isLoading = false;
        _items = _sortItemsByConfidence(result.items);
        _supermarket = result.supermarket;
        _totalFacturaGtq = result.totalFacturaGtq;
        _totalAlimentosGtq = result.totalAlimentosGtq;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = result.errorMessage ??
            'Ocurrió un error al procesar el recibo. Por favor intenta de nuevo o agrega tus ingredientes manualmente.';
      });
    }
  }

  void _toggleItem(int index) {
    setState(() {
      _items[index] = _items[index].copyWith(
        isSelected: !_items[index].isSelected,
      );
    });
  }

  void _selectAll() {
    setState(() {
      _items = _items.map((it) => it.copyWith(isSelected: true)).toList();
    });
  }

  void _deselectAll() {
    setState(() {
      _items = _items.map((it) => it.copyWith(isSelected: false)).toList();
    });
  }

  Future<void> _confirmSelected() async {
    final selected = _items.where((it) => it.isSelected).toList();
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos un alimento para agregar'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final newIngredients = selected
        .map((it) => Ingredient(name: it.standardIngredient))
        .toList();

    await _storageService.addIngredients(newIngredients);
    await _priceStorageService.savePricesFromReceipt(
      selected,
      supermarket: _supermarket,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Se agregaron ${newIngredients.length} ingredientes a tu despensa',
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Navigator.of(context).pop(newIngredients);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tokens = context.tokens;
    final selectedCount = _items.where((it) => it.isSelected).length;

    return AdaptiveAppScaffold(
      settingsSection: SettingsSection.ingredients,
      showBottomNavigation: false,
      appBar: AppBar(
        leadingWidth: appBarLeadingWidth(context),
        leading: const AppBarLeading(),
        title: const Text(
          'Escanear recibo',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ResponsiveContainer(
          padding: EdgeInsets.all(tokens.spaceLg),
          child: _isLoading
              ? const ScannerLoadingView(
                  title: 'Digitalizando recibo de supermercado...',
                  subtitle:
                      'Interpretando abreviaturas de supermercado y extrayendo precios en Quetzales (Q).',
                )
              : _errorMessage != null
                  ? ScannerErrorView(
                      iconName: 'receipt',
                      title: 'No se pudo procesar el recibo',
                      message: _errorMessage ?? '',
                      onRetry: () {
                        if (_imageBytes != null) {
                          _processImage(_imageBytes!);
                        } else {
                          setState(() {
                            _errorMessage = null;
                          });
                        }
                      },
                      onManualEntry: () => Navigator.of(context).pop(),
                    )
                  : _items.isNotEmpty
                      ? _buildResultsState(theme, colorScheme, tokens)
                      : _buildInitialPromptState(theme, colorScheme, tokens),
        ),
      ),
      bottomNavigationBar: (!_isLoading && _items.isNotEmpty)
          ? ScannerBottomConfirmBar(
              selectedCount: selectedCount,
              onConfirm: _confirmSelected,
            )
          : null,
    );
  }

  Widget _buildInitialPromptState(
    ThemeData theme,
    ColorScheme colorScheme,
    AppDesignTokens tokens,
  ) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Breakpoints.maxFocusedWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 0,
                color: colorScheme.surfaceContainerHighest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.radiusLg),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      AppSvgIcon(
                        assetName: 'receipt',
                        size: 56,
                        color: colorScheme.primary,
                      ),
                      SizedBox(height: tokens.spaceMd),
                      Semantics(
                        header: true,
                        child: Text(
                          'Extraer alimentos de factura / ticket',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: tokens.spaceSm),
                      Text(
                        'Toma una foto clara de tu recibo de supermercado para agregar automáticamente los alimentos comprados ignorando artículos de limpieza.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.spaceXl),
              FilledButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: AppSvgIcon(
                  assetName: 'camera',
                  size: 18,
                  color: colorScheme.onPrimary,
                ),
                label: const Text('Tomar foto del recibo'),
              ),
              SizedBox(height: tokens.spaceMd),
              OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: AppSvgIcon(
                  assetName: 'image',
                  size: 18,
                  color: colorScheme.primary,
                ),
                label: const Text('Elegir foto del recibo de la galería'),
              ),
              SizedBox(height: tokens.spaceXl),
              const Divider(),
              SizedBox(height: tokens.spaceMd),
              Text(
                'O prueba con un recibo de ejemplo:',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: tokens.spaceMd),
              ListTile(
                minTileHeight: 48,
                leading: AppSvgIcon(
                  assetName: 'receipt',
                  size: 22,
                  color: colorScheme.onSurfaceVariant,
                ),
                title: const Text('Recibo Despensa / Multiproducto'),
                subtitle: const Text(
                  'Arroz, frijol, fideos, embutidos y artículos del hogar',
                ),
                trailing: AppSvgIcon(
                  assetName: 'chevron_right',
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                onTap: () => _loadSamplePhoto(
                  'assets/samples/receipt/sample02.jpg',
                ),
              ),
              ListTile(
                minTileHeight: 48,
                leading: AppSvgIcon(
                  assetName: 'receipt',
                  size: 22,
                  color: colorScheme.onSurfaceVariant,
                ),
                title: const Text('Recibo Walmart'),
                subtitle: const Text('Productos naturales y semillas'),
                trailing: AppSvgIcon(
                  assetName: 'chevron_right',
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                onTap: () => _loadSamplePhoto(
                  'assets/samples/receipt/sample01.jpg',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsState(
    ThemeData theme,
    ColorScheme colorScheme,
    AppDesignTokens tokens,
  ) {
    return CustomScrollView(
      slivers: [
        if (_supermarket != null || _totalAlimentosGtq != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: tokens.spaceMd),
              child: Card(
                elevation: 0,
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.radiusMd),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: EdgeInsets.all(tokens.spaceMd),
                  child: Row(
                    children: [
                      AppSvgIcon(
                        assetName: 'store',
                        color: colorScheme.primary,
                        size: 28,
                      ),
                      SizedBox(width: tokens.spaceMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _supermarket ?? 'Supermercado',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_totalAlimentosGtq != null)
                              Text(
                                'Alimentos: Q ${_totalAlimentosGtq!.toStringAsFixed(2)}${_totalFacturaGtq != null ? " (Total factura: Q ${_totalFacturaGtq!.toStringAsFixed(2)})" : ""}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(bottom: tokens.spaceXs),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Alimentos detectados (${_items.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: _selectAll,
                      child: const Text('Todos'),
                    ),
                    TextButton(
                      onPressed: _deselectAll,
                      child: const Text('Ninguno'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverAdaptiveCardGrid(
          itemCount: _items.length,
          spacing: tokens.spaceSm,
          itemBuilder: (context, index) => _buildItemCard(
            theme,
            colorScheme,
            tokens,
            _items[index],
            index,
          ),
        ),
      ],
    );
  }

  Widget _buildItemCard(
    ThemeData theme,
    ColorScheme colorScheme,
    AppDesignTokens tokens,
    ReceiptFoodItem item,
    int index,
  ) {
    final subtitle =
        '${item.rawName}${item.unitCount > 1 ? " (${item.unitCount} unidades)" : ""}';

    return Semantics(
      button: true,
      checked: item.isSelected,
      label:
          '${item.standardIngredient}, $subtitle${item.formattedPrice != null ? ", ${item.formattedPrice}" : ""}',
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          side: BorderSide(
            color: item.isSelected
                ? colorScheme.primary
                : colorScheme.outlineVariant,
            width: item.isSelected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          onTap: () => _toggleItem(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Checkbox(
                    value: item.isSelected,
                    onChanged: (_) => _toggleItem(index),
                  ),
                ),
                SizedBox(width: tokens.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.standardIngredient,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.formattedPrice != null || !item.isHighConfidence) ...[
                  SizedBox(width: tokens.spaceSm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.formattedPrice != null)
                        Text(
                          item.formattedPrice!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      if (!item.isHighConfidence) ...[
                        if (item.formattedPrice != null)
                          const SizedBox(height: 2),
                        ScanConfidenceBadge(
                          confidence: item.confidence,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
