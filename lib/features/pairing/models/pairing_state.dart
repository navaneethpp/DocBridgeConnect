enum PairingState {
  idle,
  scanning,
  qrDetected,
  validating,
  connecting,
  socketConnected,
  authenticating,
  waitingResponse,
  paired,
  reconnecting,
  disconnected,
  failed,
}

extension PairingStateX on PairingState {
  bool get isProcessing =>
      this == PairingState.qrDetected ||
      this == PairingState.validating ||
      this == PairingState.connecting ||
      this == PairingState.socketConnected ||
      this == PairingState.authenticating ||
      this == PairingState.waitingResponse ||
      this == PairingState.reconnecting;

  bool get isTerminal =>
      this == PairingState.paired ||
      this == PairingState.disconnected ||
      this == PairingState.failed;
}
