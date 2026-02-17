import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'dart:io';

class NormOrder {
  final int orderId;
  final String date;
  final double sum;

  NormOrder({
    required this.orderId,
    required this.date,
    required this.sum
  });
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final supabase = Supabase.instance.client;
  List<NormOrder> historyList = [];
  int _loadOrderid = 0;

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _checkInternet() async {
    try {
      await InternetAddress.lookup('google.com');
      return false;
    }
    catch (e) {
      if (mounted) {
        _showMessage('Нет подключения к интернету');
      }
      return true;
    }
  }

  Future<void> _loadData() async {
    final inter = await _checkInternet();
    if (inter) {
      return;
    }

    final userId = supabase.auth.currentUser?.id;

    final historyUserList = await supabase.from('Orders').select().eq('user_id', userId.toString());
    if (historyUserList.isEmpty) {
      return;
    }
    double sumMezh = 0;
    int currentOrderNum = historyUserList.first['order_num'] as int;
    var lastItem;

    List<NormOrder> flist = [];

    final productIds = historyUserList.map((o) => o['product_id'] as int).toSet().toList();

    final products = await supabase.from('Products').select('id, Price').inFilter('id', productIds);

    final priceMap = {
      for (var p in products) 
        p['id'] as int: (p['Price'] as num).toDouble()
    };

    for (var item in historyUserList) {
      final itemOrderNum = item['order_num'] as int;
      final productId = item['product_id'] as int;
      final count = item['count'] as int;
      
      final price = priceMap[productId] ?? 0.0;
      final itemSum = (price * count * 100).round() / 100;

      if (itemOrderNum == currentOrderNum) {
        sumMezh += itemSum;
      } else {
        if (lastItem != null) {
          flist.add(NormOrder(
            orderId: currentOrderNum,
            date: lastItem['created_at'] as String,
            sum: sumMezh
          ));
        }
        
        currentOrderNum = itemOrderNum;
        sumMezh = itemSum;
      }
      
      lastItem = item;
    }

    if (lastItem != null) {
      flist.add(NormOrder(
        orderId: currentOrderNum,
        date: lastItem['created_at'] as String,
        sum: sumMezh
      ));
    }

    setState(() {
      historyList = flist;
    });
  }

  Future<void> _loadPodrobnee(int orderNum) async {
    try {
      final inter = await _checkInternet();
      if (inter) return;

      setState(() => _loadOrderid = orderNum);

      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final response = await _loadPodrobneeRetries(userId, orderNum, 2);

      if (response.isEmpty) {
        if (mounted) {
          _showMessage('Произошла ошибка, проверьте подключение и повторите попытку позже');
          setState(() => _loadOrderid = 0);
        }
        return;
      }

      if (_loadOrderid != orderNum) {
        return;
      }

      List<Map<String, dynamic>> orderItems = [];
      double totalSum = 0;

      for (var item in response) {
        final product = item['Products'] as Map<String, dynamic>;
        final productName = product['Name'] ?? 'Без названия';
        final price = (product['Price'] as num).toDouble();
        final count = item['count'] as int;
        final itemSum = price * count;
        totalSum += itemSum;

        orderItems.add({
          'name': productName,
          'price': price,
          'count': count,
          'sum': itemSum,
        });
      }

      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text('Заказ №$orderNum', style: AppTheme.h1),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var item in orderItems) ...[
                    Text('• ${item['name']}', style: AppTheme.body),
                    SizedBox(height: 4),
                    Text('  ${item['price'].toStringAsFixed(2)} руб. × ${item['count']} шт.', style: AppTheme.body),
                    Text('  Сумма: ${item['sum'].toStringAsFixed(2)} руб.', style: AppTheme.body),
                    SizedBox(height: 12),
                  ],                
                  Divider(thickness: 1, color: AppTheme.textPrimary, height: 24),                
                  Text('Итого: ${totalSum.toStringAsFixed(2)} руб.', style: AppTheme.h1),
                ],
              ),
            ),
            actions: [
              PrimaryButton(onPressed: () => Navigator.pop(context), text: 'Закрыть'),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Ошибка загрузки деталей: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _loadOrderid = 0);
      }
    }
  }

  Future<dynamic> _loadPodrobneeRetries(String userId, int orderNum, int retries) async {
    for (int i = 0; i <= retries; i++) {
      try {
        return await supabase.from('Orders').select('''id, count, product_id, Products!inner (Name, Price)''').eq('user_id', userId.toString()).eq('order_num', orderNum).timeout(Duration(seconds: 10));
      } 
      on TimeoutException {
        await Future.delayed(Duration(seconds: 3));
      }
      catch(_) {
        await Future.delayed(Duration(seconds: 3));
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppHeader(title: 'История заказов', onBack: () => Navigator.pop(context)),
      body: (historyList.isNotEmpty) ? ListView.builder(
        itemCount: historyList.length,
        itemBuilder: (context, index) {
          final elem = historyList[index];
          return Card(
            margin: const EdgeInsets.all(8),
            child: ListTile(
              title: Text('Стоимость:\n${elem.sum.toString()} руб.'),
              subtitle: Text('Дата: ${elem.date.toString().substring(0, 10)}'),
              trailing: _loadOrderid == elem.orderId ? SecondaryButton(text: '...') : PrimaryButton(onPressed: () async {
                await _loadPodrobnee(elem.orderId);
              }, text: 'Подробнее'),
            ),
          );
        },
      ) : const Center(
        child: Column(
          children: [
            CircularProgressIndicator(),
            Text('Загрузка', style: AppTheme.hint)
          ],
        )
      )
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}