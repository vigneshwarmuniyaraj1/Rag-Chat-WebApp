class ProcessResult {
  const ProcessResult({this.chunksCreated = 0});

  final int chunksCreated;

  factory ProcessResult.fromJson(Map<String, dynamic> json) {
    final stored = json['stored'] ?? json['chunksCreated'];
    return ProcessResult(chunksCreated: stored is int ? stored : 0);
  }
}
