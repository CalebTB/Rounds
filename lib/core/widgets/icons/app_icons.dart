/// Every icon the app draws, by name. Each is a file in `assets/icons/`,
/// copied path for path from the board named at the top of the file.
/// A screen names an icon here and never types a path.
enum AppIcons {
  tabHome('tab_home_outline'),
  tabHomeCurrent('tab_home_filled'),
  tabEvents('tab_events_outline'),
  tabEventsCurrent('tab_events_filled', hasGround: true),
  tabCrew('tab_crew_outline'),
  tabCrewCurrent('tab_crew_filled'),
  tabMoney('tab_money_outline'),
  tabMoneyCurrent('tab_money_filled', hasGround: true),
  back('back'),
  chevronForward('chevron_forward'),
  bell('bell'),
  plus('plus'),
  minus('minus'),
  share('share'),
  more('more'),
  close('close'),
  check('check'),

  /// The check at the lighter stroke MvpNotify draws beside its other
  /// row icons (Allow notifications' "Answers and changes").
  checkLight('check_light'),
  alert('alert'),
  retry('retry'),
  offline('offline'),
  calendar('calendar'),
  place('place'),
  person('person'),
  edit('edit'),
  link('link'),
  mail('mail'),
  plane('plane'),
  repeat('repeat'),
  gift('gift'),
  money('money'),

  /// The bars on the New event sheet's Poll the group (MvpNew; Sprint 7).
  poll('poll'),

  /// The sliders of the Crew tab's Group settings button (MvpCrew;
  /// Sprint 8).
  settings('settings');

  const AppIcons(this._file, {this.hasGround = false});

  final String _file;

  /// True when part of the icon is the ground showing through (the line on
  /// the filled calendar, the sign on the filled coin). That part is drawn
  /// in the colour behind the icon.
  final bool hasGround;

  String get assetPath => 'assets/icons/$_file.svg';
}
