const limiteConsulta = Duration(seconds: 20);

Future<T> consultaAcotada<T>(Future<T> Function() cargar) =>
    Future<T>.sync(cargar).timeout(limiteConsulta);
