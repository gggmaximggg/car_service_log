abstract class Telemetry {
  Future<void> event(String name);
  Future<void> screen(String name);
  Future<void> reportTestError();
}

class NoopTelemetry implements Telemetry {
  const NoopTelemetry();
  @override
  Future<void> event(String name) async {}
  @override
  Future<void> screen(String name) async {}
  @override
  Future<void> reportTestError() async {}
}
