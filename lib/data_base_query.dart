import 'dart:convert';
import 'dart:math';
import 'package:quiz_game/quiz.dart';
import 'package:http/http.dart' as http; 

class DataBaseQuery {
  final int DEFAULT_NUMBER_QUESTION = 10;
  List<Quiz> quiz = [];
  String url = 'https://opentdb.com/api.php?amount=50&category=15&type=boolean&encode=url3986';

  DataBaseQuery._internal();

  static Future<DataBaseQuery> create() async {
    var db = DataBaseQuery._internal();
    await db.get_data_base(); 
    return db;
  }

  Future<int> get_data_base() async{
    try{
      http.Response response = await http.get(Uri.parse(url));

      if(response.statusCode == 200){
        Map<String , dynamic> data = jsonDecode(response.body);

        if(data['response_code'] == 0){
          List<dynamic> results = data['results'];

         for(var result in results ){
           
            String rawCorrectAnswer = Uri.decodeComponent(result['correct_answer']);
            String rawIncorrectAnswer = Uri.decodeComponent(result['incorrect_answers'][0]); 
            
            bool correctAnswerBool = rawCorrectAnswer == "True";
            bool incorrectAnswerBool = rawIncorrectAnswer == "True";

            Quiz tempquiz = Quiz(
              question: Uri.decodeComponent(result['question']),
              correct_answer: correctAnswerBool, 
              incorrect_answers: incorrectAnswerBool, 
              difficulty: Uri.decodeComponent(result['difficulty']));

            quiz.add(tempquiz);
          }
        }else{
          print('API error: response_code is not 0. Code: ${data['response_code']}');
          return 1;
        }
      }else{
        print('HTTP request error: status code ${response.statusCode}');
        return 1;
      }
    }catch(e){
      print('An error occurred: $e');
      return 1;
    }
    return 0;
  }


  List<Quiz> int_quiz() {
    return random_quiz(DEFAULT_NUMBER_QUESTION);
  }

  List<Quiz> random_quiz(int num){

    if (num >= quiz.length) {
      return quiz; 
    }

    List<Quiz> shuffledList = List.from(quiz);
    
    shuffledList.shuffle(Random());
    
    return shuffledList.sublist(0, num);
  }

}