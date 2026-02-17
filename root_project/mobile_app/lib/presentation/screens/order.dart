import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:probafluttersam1/presentation/screens/productc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import '../app_roter.dart';
import 'dart:io';

class Cards {
  final int id;
  final String number;
  final String date;
  final int cvv;

  Cards({
    required this.id,
    required this.number,
    required this.date,
    required this.cvv
  });
}

class ExpiryInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);

    String newText = '';
    if (digits.length >= 3) {
      newText = '${digits.substring(0, 2)}/${digits.substring(2)}';
    } else if (digits.isNotEmpty) {
      newText = digits;
    }

    int selectionIndex = newText.length;
    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: selectionIndex),
    );
  }
}

class OrderScreen extends StatefulWidget {
  final sumOfPrice;
  final products;
  const OrderScreen({super.key, required this.sumOfPrice, required this.products});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final _nomerCtl = TextEditingController();
  final _dataCtl = TextEditingController();
  final _codeCtl = TextEditingController();
  List<Cards> _cards = [];
  int _selectedCard = 0;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _showMessage(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _checkInternet() async {
    try {
      await InternetAddress.lookup('google.com');
      return false;
    }
    catch (e) {
      _showMessage('Нет подключения к интернету');
      return true;
    }
  }

  Future<void> _loadData() async {
    final inter = await _checkInternet();
    if (inter) {
      return;
    }

    final userId = supabase.auth.currentUser?.id;

    final cardsList = await supabase.from('Cards').select().eq('user_id', userId.toString());
    final fList = (cardsList as List).map((item) {
      return Cards(id: item['id'], number: item['number'], date: item['date'], cvv: item['cvv']);
    }).toList();
    setState(() {
      _cards = fList;
    });
  }

  Future<void> _showReck() async {
    final inter = await _checkInternet();
    if (inter) {
      return;
    }

    showDialog(context: context, builder: (context) {
      return AlertDialog(title: Text('Карта'), content: 
        SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nomerCtl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Номер карты'),
                maxLength: 16,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
              ),
              SizedBox(height: 10,),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 2,
                    child:
                      TextFormField(
                      controller: _dataCtl,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(labelText: 'Действительно до'),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        ExpiryInputFormatter(),
                        LengthLimitingTextInputFormatter(5),
                      ],
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child:
                      TextFormField(
                      controller: _codeCtl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'CVV', counterText: ''),
                      obscureText: true,
                      maxLength: 3,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                    )
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          SecondaryButton(onPressed: () {
            _codeCtl.clear();
            _dataCtl.clear();
            _nomerCtl.clear();
            Navigator.pop(context);
          }, text: 'Отмена'),
          PrimaryButton(onPressed: () async {
            if (_nomerCtl.text.length < 16 || _dataCtl.text.length < 5 || _codeCtl.text.length < 3) {
              _showMessage('Введите корректные данные');
              return;
            }

            try {
              final userId = supabase.auth.currentUser?.id;

              final prCard = await supabase.from('Cards').select('number').eq('user_id', userId.toString()).eq('number', _nomerCtl.text);
              if (prCard.isNotEmpty) {
                _showMessage('Карта с таким номером уже привязана.');
                return;
              }

              await supabase.from('Cards').insert({'user_id': userId.toString(), 'number': _nomerCtl.text, 'date': _dataCtl.text, 'cvv': _codeCtl.text});
              _showMessage('Карта успешно добавлена');
              setState(() {_loadData();});
            } catch (e) {
              _showMessage('Произошла ошибка, повторите попытку позже.');
              debugPrint('Ошибка при добавлении карты: ${e.toString()}');
            }

            _codeCtl.clear();
            _dataCtl.clear();
            _nomerCtl.clear();
            Navigator.pop(context);
          }, text: 'Добавить карту')
        ],);
    }); 
  }

  Future<void> _oplataOnlyne() async {
    final inter = await _checkInternet();
    if (inter) {
      return;
    }

    if (_cards.isEmpty) {
      _showMessage('Добавте карту для оплаты.');
      return;
    }

    if (_selectedCard == 0) {
      _showMessage('Выберите карту для оплаты.');
      return;
    }

    final userId = supabase.auth.currentUser?.id;

    try {
      final orders = await supabase.from('Orders').select('order_num').eq('user_id', userId.toString());
      final int orderNum;

      if (orders.isEmpty) {
        orderNum = 1;
      }
      else {
        orderNum = (orders.last['order_num'] as num).toInt() + 1;
      }

      for (var item in widget.products) {
        await supabase.from('Orders').insert({'user_id': userId, 'product_id': item.id, 'count': item.countInBucket, 'order_num': orderNum});
        await supabase.from('Products').update({'Count': item.count - item.countInBucket}).eq('id', item.id);
        await supabase.from('BucketShop').delete().eq('user_id', userId.toString());
      }

      showDialog(context: context, builder: (_) => AlertDialog(title: Text('Заказ успешно оплачен', style: AppTheme.h1), content: Text('Спасибо', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductcScreen())), text: 'ОК')]));
    }
    catch (e) {
      _showMessage(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppHeader(title: 'Оформление заказа', onBack: () => Navigator.pop(context)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.padding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 14),
              PrimaryButton(text: 'Проверте информацию о получении заказа', onPressed: () => Navigator.pushNamed(context, AppRouter.checkout)),
              SizedBox(height: 14),
              Text('Способ оплаты:', style: AppTheme.h1,),
              SizedBox(height: 14),
              if (_cards.isNotEmpty) ... [
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _cards.length,
                    itemBuilder: (context, index) {
                      final card = _cards[index];
                      return SizedBox(
                        width: 200,
                        child: Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                              title: Text('**** **** **** ${card.number.substring(12)}', style: AppTheme.body),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${card.date}\t***', style: AppTheme.body),
                                  _selectedCard == card.id ? SecondaryButton(text: 'Выбранно', onPressed: () => setState(() {_selectedCard = 0;}),) : PrimaryButton(text: 'Выбрать', onPressed: () => setState(() {_selectedCard = card.id;})),
                                ]
                              ),
                              trailing: null
                              )
                            ],
                          )
                        )
                      );
                    }
                  )
                )
              ],
              PrimaryButton(text: 'Добавить карту', onPressed: _showReck),
              SizedBox(height: 14),
              Text('Ваш заказ: \t ${widget.sumOfPrice} руб.', style: AppTheme.hint,),
              SizedBox(height: 14),
              Spacer(),
              PrimaryButton(text: 'Оплатить онлайн', onPressed: _oplataOnlyne)
            ],
          ),
        ),
      )
    );
  }

  @override
  void dispose() {
    _codeCtl.dispose();
    _dataCtl.dispose();
    _nomerCtl.dispose();
    super.dispose();
  }
}