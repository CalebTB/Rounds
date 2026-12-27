import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'search_from.dart';
import 'search_route.dart';

/// Whether the group [groupId] has search, which only a group with
/// Rounds+ does: a screen shows its [SearchGlass] only then, and nothing
/// in its place otherwise, no gap, lock or word (Caleb, Dec 27). A phone
/// that doesn't know yet shows none (plan, Decided 18). Null, for nobody's
/// group, has none.
bool hasSearch(WidgetRef ref, String? groupId) =>
    groupId != null && ref.watch(searchGlassProvider(groupId));

/// Whether one group's magnifying glass shows, by the group's id, and
/// whether the next glass to appear pops in (Motion 76): only when
/// Rounds+ really starts while Rounds is open, a no then a yes from
/// `groupHasPlusProvider`. A first answer of yes is no start.
final searchGlassProvider = NotifierProvider.autoDispose
    .family<SearchGlassShown, bool, String>(SearchGlassShown.new);

class SearchGlassShown extends Notifier<bool> {
  SearchGlassShown(this.groupId);

  final String groupId;

  /// The last answer the phone was sure of, once there is one.
  bool? _had;
  bool _pops = false;

  /// It is worked out from the answer each time that changes, never set
  /// from a listener: an answer can land while a screen is being built.
  @override
  bool build() {
    final now = ref.watch(groupHasPlusProvider(groupId));
    final has = now.value;
    // Still asking: what showed before stays, or the free look.
    if (now.isLoading || has == null) return _had ?? has ?? false;
    if (!has) {
      _pops = false;
    } else if (_had == false) {
      _pops = true;
    }
    return _had = has;
  }

  /// Whether the glass that is appearing now pops in. True once for each
  /// start of Rounds+.
  bool takePop() {
    final pops = _pops;
    _pops = false;
    return pops;
  }
}

/// The magnifying glass that opens a group's search (V2SearchFromEvents),
/// for a screen's top bar. Show it only when [hasSearch].
///
/// When Rounds+ starts while its screen is open it pops in once, on
/// `easePop` in `durationFast` (Motion 76); with Reduce Motion on it
/// fades in. When Rounds+ ends it is simply gone. Tapped, it grows into
/// the search field (`SearchPage`).
class SearchGlass extends ConsumerStatefulWidget {
  const SearchGlass({super.key, required this.groupId, required this.from});

  final String groupId;

  /// The screen it is on, which decides what the results lead with.
  final SearchFrom from;

  @override
  ConsumerState<SearchGlass> createState() => _SearchGlassState();
}

class _SearchGlassState extends ConsumerState<SearchGlass>
    with SingleTickerProviderStateMixin {
  AnimationController? _pop;

  @override
  void initState() {
    super.initState();
    final pops = ref
        .read(searchGlassProvider(widget.groupId).notifier)
        .takePop();
    if (pops) {
      _pop = AnimationController(
        vsync: this,
        duration: AppDurations.durationFast,
        animationBehavior: ReduceMotion.behavior,
      )..forward();
    }
  }

  @override
  void dispose() {
    _pop?.dispose();
    super.dispose();
  }

  void _open() {
    final box = context.findRenderObject();
    final glass = box is RenderBox && box.hasSize
        ? Rect.fromCenter(
            center: box.localToGlobal(box.size.center(Offset.zero)),
            width: AppSizes.iconButton,
            height: AppSizes.iconButton,
          )
        : null;
    final location = Uri(
      path: AppRoutes.search(widget.groupId),
      queryParameters: {AppRoutes.searchFromQuery: widget.from.wireName},
    );
    unawaited(
      context.push(
        location.toString(),
        extra: glass == null ? null : SearchOpening(glass: glass),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final button = AppIconButton(
      icon: AppIcons.search,
      semanticLabel: AppLocalizations.of(context).searchGlass,
      onPressed: _open,
    );
    final pop = _pop;
    if (pop == null) return button;
    if (ReduceMotion.isOn(context)) {
      return FadeTransition(opacity: pop, child: button);
    }
    return ScaleTransition(
      scale: CurvedAnimation(parent: pop, curve: AppEasing.easePop),
      child: button,
    );
  }
}
