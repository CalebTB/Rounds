// Every board the app has built and has goldens for, sprint by sprint.
// docs/built-boards.json lists the same boards; scripts/check_board_shots.py
// checks the two agree, and that each board has its pictures.
import 'board_shot.dart';
import 'sprint_01_crew_shots.dart';
import 'sprint_03_santa_shots.dart';

final List<BoardShot> boardShots = [...sprint01Shots, ...sprint03Shots];
