class Investment {
  final int? id;
  final String investorName;
  final int investedMoney;
  final String investedTo;

  const Investment({
    this.id,
    required this.investorName,
    required this.investedMoney,
    required this.investedTo,
  });

  factory Investment.fromJson(Map<String, dynamic> json) => Investment(
        id: json['investors_id'] as int?,
        investorName: json['investors_name'] as String,
        investedMoney: json['invested_money'] as int,
        investedTo: json['invested_to'] as String,
      );

  Map<String, dynamic> toJson() => {
        'investors_name': investorName,
        'invested_money': investedMoney,
        'invested_to': investedTo,
      };
}
