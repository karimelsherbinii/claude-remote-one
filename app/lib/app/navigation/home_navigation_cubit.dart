import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'home_destination.dart';

@injectable
class HomeNavigationCubit extends Cubit<HomeDestination> {
  HomeNavigationCubit() : super(HomeDestination.manager);

  void open(HomeDestination destination) => emit(destination);
}
