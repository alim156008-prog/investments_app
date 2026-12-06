class Investment {
  final int? id;
  final String investorName;
  final int investedMoney;
  final String investedTo;
  final DateTime investedDate;

  const Investment({
    this.id,
    required this.investorName,
    required this.investedMoney,
    required this.investedTo,
    required this.investedDate,
  });

  factory Investment.fromJson(Map<String, dynamic> json) => Investment(
        id: json['investors_id'] as int?,
        investorName: json['investors_name'] as String,
        investedMoney: json['invested_money'] as int,
        investedTo: json['invested_to'] as String,
        // берём только 'ГГГГ-ММ-ДД' на случай, если придёт полная ISO-строка
        investedDate: DateTime.parse((json['invested_date'] as String).substring(0, 10)),
      );

  Map<String, dynamic> toJson() => {
        'investors_name': investorName,
        'invested_money': investedMoney,
        'invested_to': investedTo,
        'invested_date': '${investedDate.year.toString().padLeft(4, '0')}-'
            '${investedDate.month.toString().padLeft(2, '0')}-'
            '${investedDate.day.toString().padLeft(2, '0')}',
      };
}
