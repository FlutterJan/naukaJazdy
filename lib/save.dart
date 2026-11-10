import 'package:shared_preferences/shared_preferences.dart';

class Dataa {
  final int number;
  final bool correct;
  final bool isSaved;

  Dataa(this.number, this.correct, this.isSaved);
}

saveData(Dataa data, List<String> lista) async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(data.number.toString(), [
    data.number.toString(),
    data.correct.toString(),
    data.isSaved.toString()
  ]);

  if (!lista.contains(data.number.toString())) {
    lista.add(data.number.toString());
  }
  await prefs.setStringList("ListaZadan", lista);
}

Future<List<String>?> loadData() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  return prefs.getStringList("ListaZadan");
}

Future<Dataa?> loadDataa(int number) async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  List<String>? data = prefs.getStringList(number.toString());
  if (data != null && data.length >= 3) {
    int parsedNumber = int.tryParse(data[0]) ?? 0;
    bool parsedCorrect = data[1] == 'true';
    bool parsedIsSaved = data[2] == 'true';

    return Dataa(parsedNumber, parsedCorrect, parsedIsSaved);
  }
  return null;
}

void updateList(List<String> lista) async {
  List<String>? fetchedData = await loadData();
  if (fetchedData != null) {
    lista.addAll(fetchedData);
  }
}