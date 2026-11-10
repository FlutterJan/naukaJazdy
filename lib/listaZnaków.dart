import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/data/models/road_sign_model.dart';
import 'package:nauka_jazdy/data/repositories/road_sign_repository.dart';
import 'package:nauka_jazdy/features/signs/widgets/road_sign_badge.dart';
import 'package:nauka_jazdy/tlumaczenia.dart';

/// Ekran wyświetlający listę znaków drogowych z lokalnej bazy offline
/// (`assets/road_signs_pl.json`) wraz z wyszukiwarką i szczegółową zasadą WORD.
class ListaZnakow extends StatefulWidget {
  final String? categoryId;
  // Zachowane dla wstecznej kompatybilności wywołań.
  // ignore: non_constant_identifier_names
  final String URL;
  final String name;

  const ListaZnakow({
    super.key,
    this.categoryId,
    // ignore: non_constant_identifier_names
    this.URL = '',
    required this.name,
  });

  @override
  State<ListaZnakow> createState() => _ListaZnakowState();
}

class _ListaZnakowState extends State<ListaZnakow> {
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<RoadSignModel>> _signsFuture;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _signsFuture = _loadOfflineSigns();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<RoadSignModel>> _loadOfflineSigns() async {
    await RoadSignRepository.instance.ensureInitialized();
    final String key =
        (widget.categoryId != null && widget.categoryId!.isNotEmpty)
            ? widget.categoryId!
            : widget.URL;
    return RoadSignRepository.instance.getSignsForCategory(key);
  }

  List<RoadSignModel> _filterSigns(List<RoadSignModel> signs) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return signs;
    return signs.where((sign) {
      return sign.code.toLowerCase().contains(q) ||
          sign.namePl.toLowerCase().contains(q) ||
          sign.getLocalizedName(T.aktualnyJezyk).toLowerCase().contains(q) ||
          sign.descriptionPl.toLowerCase().contains(q);
    }).toList();
  }

  void _showSignDetails(
    BuildContext context,
    RoadSignModel sign,
    double uiWidth,
  ) {
    final String localizedName = sign.getLocalizedName(T.aktualnyJezyk);
    showModalBottomSheet<void>(
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      context: context,
      builder: (ctx) => Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: uiWidth,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Color.fromARGB(255, 248, 249, 251),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.all(uiWidth * 0.075),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                RoadSignBadge(
                  code: sign.code,
                  category: sign.category,
                  svgOrIconType: sign.svgOrIconType,
                  imageUrl: sign.imageUrl,
                  size: 132,
                  showCodeLabel: true,
                ),
                const SizedBox(height: 18),
                Text(
                  localizedName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                    color: const Color.fromARGB(230, 24, 28, 36),
                    fontSize: uiWidth * 0.052,
                  ),
                ),
                if (T.aktualnyJezyk != 0 && localizedName != sign.namePl) ...[
                  const SizedBox(height: 6),
                  Text(
                    sign.namePl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Inter',
                      color: const Color.fromARGB(140, 30, 30, 30),
                      fontSize: uiWidth * 0.036,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  sign.descriptionPl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Inter',
                    height: 1.5,
                    color: const Color.fromARGB(210, 30, 30, 30),
                    fontSize: uiWidth * 0.038,
                  ),
                ),
                if (sign.legalRule.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFFFD54F),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.school,
                              size: 18,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Zasada na egzamin WORD',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                  fontSize: uiWidth * 0.034,
                                  color: const Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          sign.legalRule,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                            fontSize: uiWidth * 0.035,
                            color: const Color(0xFF451A03),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double rawWidth = MediaQuery.of(context).size.width;
    final double rawHeight = MediaQuery.of(context).size.height;
    final double uiWidth = rawWidth > 600 ? 600 : rawWidth;

    return Scaffold(
      backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
      appBar: AppBar(
        leading: IconButton(
          icon: Container(
            margin: const EdgeInsets.only(left: 8),
            child: const Icon(Icons.arrow_back_ios),
          ),
          onPressed: () {
            if (GoRouter.maybeOf(context)?.canPop() ?? false) {
              context.pop();
            } else {
              GoRouter.maybeOf(context)?.go('/knowledge');
            }
          },
        ),
        surfaceTintColor: const Color.fromRGBO(240, 240, 240, 1),
        backgroundColor: const Color.fromRGBO(240, 240, 240, 1),
        title: Text(
          T.t(widget.name),
          textAlign: TextAlign.left,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            color: Color.fromARGB(220, 30, 30, 30),
          ),
        ),
      ),
      body: Center(
        child: SizedBox(
          width: uiWidth,
          child: FutureBuilder<List<RoadSignModel>>(
            future: _signsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.black54),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      T.t('Brak znaków lub problem z połączeniem.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: Colors.grey,
                      ),
                    ),
                  ),
                );
              }

              final allSigns = snapshot.data ?? const <RoadSignModel>[];
              final filteredSigns = _filterSigns(allSigns);

              if (allSigns.isEmpty) {
                return Center(
                  child: Text(
                    T.t('Brak znaków lub problem z połączeniem.'),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.grey,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      uiWidth * 0.042,
                      8,
                      uiWidth * 0.042,
                      8,
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Szukaj po kodzie (np. A-7) lub nazwie...',
                        hintStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.black45,
                        ),
                        prefixIcon: const Icon(
                          CupertinoIcons.search,
                          size: 18,
                          color: Colors.black54,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear,
                                  size: 18,
                                  color: Colors.black54,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filteredSigns.isEmpty
                        ? const Center(
                            child: Text(
                              'Brak znaków pasujących do wyszukiwania.',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: Colors.black54,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.symmetric(
                              vertical: rawHeight * 0.01,
                            ),
                            itemCount: filteredSigns.length,
                            physics: const BouncingScrollPhysics(),
                            itemBuilder: (BuildContext context, int index) {
                              final sign = filteredSigns[index];
                              final displayName =
                                  sign.getLocalizedName(T.aktualnyJezyk);

                              return Container(
                                margin: EdgeInsets.symmetric(
                                  horizontal: uiWidth * 0.042,
                                  vertical: uiWidth * 0.02,
                                ),
                                decoration: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.07),
                                      spreadRadius: 1,
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24.0),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(24.0),
                                    onTap: () =>
                                        _showSignDetails(context, sign, uiWidth),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  displayName,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontFamily: 'Inter',
                                                    color:
                                                        const Color.fromARGB(
                                                            225, 24, 28, 36),
                                                    fontSize: uiWidth * 0.042,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  sign.descriptionPl,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w400,
                                                    fontFamily: 'Inter',
                                                    height: 1.35,
                                                    color:
                                                        const Color.fromARGB(
                                                            145, 30, 30, 30),
                                                    fontSize: uiWidth * 0.032,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          RoadSignBadge(
                                            code: sign.code,
                                            category: sign.category,
                                            svgOrIconType: sign.svgOrIconType,
                                            imageUrl: sign.imageUrl,
                                            size: uiWidth * 0.17,
                                            showCodeLabel: true,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
