/// AI difficulty tiers for offline single-player Chess matches.
enum AiDifficulty {
  beginner(
    label: '초급',
    description: '체스 입문자를 위한 편안한 난이도',
    maxDepth: 2,
    maxThinkMs: 300,
    minDisplayDelayMs: 280,
    useOpeningBook: false,
  ),
  intermediate(
    label: '중급',
    description: '기본 전술과 기물 교환을 읽는 균형 난이도',
    maxDepth: 3,
    maxThinkMs: 600,
    minDisplayDelayMs: 320,
    useOpeningBook: true,
  ),
  advanced(
    label: '고급',
    description: '오프닝 정석과 포크·핀 전술을 구사하는 난이도',
    maxDepth: 4,
    maxThinkMs: 1200,
    minDisplayDelayMs: 340,
    useOpeningBook: true,
  ),
  expert(
    label: '전문가',
    description: '깊은 탐색과 정교한 엔드게임을 구사하는 최고 난이도',
    maxDepth: 6,
    maxThinkMs: 2400,
    minDisplayDelayMs: 380,
    useOpeningBook: true,
  );

  const AiDifficulty({
    required this.label,
    required this.description,
    required this.maxDepth,
    required this.maxThinkMs,
    required this.minDisplayDelayMs,
    required this.useOpeningBook,
  });

  final String label;
  final String description;
  final int maxDepth;
  final int maxThinkMs;
  final int minDisplayDelayMs;
  final bool useOpeningBook;
}
