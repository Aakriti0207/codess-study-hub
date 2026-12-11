import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/subject_offering.dart';
import '../../data/repositories/academic_repository.dart';
import 'subject_results_dropdown.dart';

class SubjectSearchField extends StatefulWidget {
  const SubjectSearchField({super.key, this.homepage = false});

  final bool homepage;

  @override
  State<SubjectSearchField> createState() => _SubjectSearchFieldState();
}

class _SubjectSearchFieldState extends State<SubjectSearchField> {
  final _query = TextEditingController();
  final _focus = FocusNode();
  final _dropdown = OverlayPortalController();
  final _tapGroup = Object();
  final _highlightedKey = GlobalKey();
  List<SubjectOffering> _matches = const [];
  int _highlighted = 0;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _query.addListener(_updateQuery);
    _focus.addListener(_updateFocus);
  }

  @override
  void dispose() {
    _query.removeListener(_updateQuery);
    _focus.dispose();
    _query.dispose();
    super.dispose();
  }

  String _lastQuery = '';
  void _updateQuery() {
    if (_query.text == _lastQuery) return;
    _lastQuery = _query.text;
    setState(() {
      _matches = const AcademicRepository().searchOfferings(_lastQuery);
      _highlighted = 0;
    });
    if (_lastQuery.trim().isEmpty) {
      _dropdown.hide();
      return;
    }
    _focus.requestFocus();
    _dropdown.show();
  }

  void _updateFocus() {
    if (!mounted) return;
    setState(() {});
    if (_focus.hasFocus && _query.text.trim().isNotEmpty) {
      _dropdown.show();
    } else {
      _dropdown.hide();
    }
  }

  void _select(SubjectOffering offering) {
    _dropdown.hide();
    _focus.unfocus();
    final path = '/subjects/${offering.id}';
    if (GoRouterState.of(context).uri.path != path) context.push(path);
  }

  void _submit() {
    if (_dropdown.isShowing && _matches.isNotEmpty) {
      _select(_matches[_highlighted]);
    } else if (_query.text.trim().isNotEmpty) {
      _dropdown.show();
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter &&
        _dropdown.isShowing &&
        _query.value.composing.isCollapsed) {
      _submit();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape && _dropdown.isShowing) {
      _dropdown.hide();
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.arrowUp) &&
        _query.text.trim().isNotEmpty) {
      if (!_dropdown.isShowing) {
        _dropdown.show();
      } else if (_matches.isNotEmpty) {
        final next =
            _highlighted + (key == LogicalKeyboardKey.arrowDown ? 1 : -1);
        setState(() => _highlighted = next % _matches.length);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final option = _highlightedKey.currentContext;
        if (option != null) Scrollable.ensureVisible(option, alignment: .5);
      });
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final capsule = !widget.homepage;
    final border = BorderRadius.circular(999);
    final decoration = capsule
        ? InputDecoration(
            hintText: 'Search subjects',
            isDense: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsetsDirectional.fromSTEB(
              14,
              12,
              14,
              12,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: AppColors.muted,
            ),
            prefixIconConstraints: const BoxConstraints.tightFor(
              width: 42,
              height: 46,
            ),
            suffixIcon: _query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear subject search',
                    icon: const Icon(Icons.close_rounded, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 42,
                      height: 46,
                    ),
                    onPressed: () {
                      _query.clear();
                      _focus.requestFocus();
                    },
                  ),
            suffixIconConstraints: const BoxConstraints.tightFor(
              width: 42,
              height: 46,
            ),
          )
        : const InputDecoration(
            labelText: 'Subject',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            hintText: 'Try DAA, DBMS, OS...',
          );
    final field = TextField(
      controller: _query,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _submit(),
      onTap: () {
        if (_query.text.trim().isNotEmpty) _dropdown.show();
      },
      onTapOutside: (_) => _focus.unfocus(),
      groupId: _tapGroup,
      decoration: decoration,
      textAlignVertical: capsule ? TextAlignVertical.center : null,
      style: const TextStyle(fontSize: 13),
    );

    final search = Focus(
      canRequestFocus: false,
      onKeyEvent: _onKey,
      child: SubjectResultsDropdown(
        controller: _dropdown,
        tapGroup: _tapGroup,
        results: _matches,
        emptyMessage: 'No subjects match your search.',
        highlighted: _highlighted,
        highlightedKey: _highlightedKey,
        onSelect: _select,
        onDismiss: () {
          _dropdown.hide();
          _focus.unfocus();
        },
        child: capsule
            ? MouseRegion(
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    borderRadius: border,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xeb12100f), Color(0xe6242221)],
                    ),
                    border: Border.all(
                      color: AppColors.accent.withValues(
                        alpha: _focus.hasFocus ? .68 : (_hovered ? .40 : .24),
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(
                          alpha: _focus.hasFocus ? .13 : .035,
                        ),
                        blurRadius: _focus.hasFocus ? 12 : 6,
                      ),
                    ],
                  ),
                  child: field,
                ),
              )
            : Row(
                children: [
                  Expanded(child: field),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Search subjects',
                    child: FilledButton(
                      onPressed: () {
                        _focus.requestFocus();
                        if (_query.text.trim().isNotEmpty) _dropdown.show();
                      },
                      style: FilledButton.styleFrom(
                        fixedSize: const Size(50, 50),
                        padding: EdgeInsets.zero,
                      ),
                      child: const Icon(Icons.search_rounded, size: 21),
                    ),
                  ),
                ],
              ),
      ),
    );
    if (capsule) return search;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        search,
        const SizedBox(height: 12),
        TapRegion(
          groupId: _tapGroup,
          child: Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Popular',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              for (final code in ['DAA', 'DBMS', 'CN', 'OS'])
                ActionChip(
                  label: Text(code, style: const TextStyle(fontSize: 11)),
                  backgroundColor: AppColors.elevated,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  onPressed: () {
                    _query.value = TextEditingValue(
                      text: code,
                      selection: TextSelection.collapsed(offset: code.length),
                    );
                    _focus.requestFocus();
                    _dropdown.show();
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
