import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════
//  Veri Modelleri (yerel, provider bağımsız)
// ═══════════════════════════════════════════════════════════
class LoanInfo {
  final String bankName;
  final String loanType;
  final IconData icon;
  final double originalAmount;
  final double remainingAmount;
  final double monthlyPayment;
  final double monthlyInterestRate; // yüzde olarak: 2.89
  final int totalInstallments;
  final int paidInstallments;
  final int dueDayOfMonth; // her ayın kaçında
  final DateTime startDate;

  const LoanInfo({
    required this.bankName,
    required this.loanType,
    required this.icon,
    required this.originalAmount,
    required this.remainingAmount,
    required this.monthlyPayment,
    required this.monthlyInterestRate,
    required this.totalInstallments,
    required this.paidInstallments,
    required this.dueDayOfMonth,
    required this.startDate,
  });

  int get remainingInstallments => totalInstallments - paidInstallments;
  double get paidPercent => paidInstallments / totalInstallments;
  int get nextInstallmentNumber => paidInstallments + 1;

  DateTime get nextDueDate {
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, dueDayOfMonth);
    if (d.isBefore(now)) {
      d = DateTime(now.year, now.month + 1, dueDayOfMonth);
    }
    return d;
  }

  int get daysUntilNext {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextDueDate.difference(today).inDays;
  }
}

class LoanInstallment {
  final int number;
  final DateTime date;
  final double total;
  final double principal;
  final double interest;
  final bool paid;

  const LoanInstallment({
    required this.number,
    required this.date,
    required this.total,
    required this.principal,
    required this.interest,
    required this.paid,
  });
}

enum LoanPlanFilter { all, paid, unpaid }
