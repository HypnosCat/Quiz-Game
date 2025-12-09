class Quiz {
  late String _question;
  late bool _correct_answer;
  late String _difficulty;
  late bool _incorrect_answers;

  Quiz({required String question , required bool correct_answer, required bool incorrect_answers ,required String difficulty }):
  _question = question,
  _correct_answer = correct_answer,
  _incorrect_answers = incorrect_answers,
  _difficulty = difficulty
  {}

  String get_question(){
    return _question;
  }

  String get_difficulty(){
    return _difficulty;
  }

  bool get_incorrect_answers(){
    return _incorrect_answers;
  }  
  bool get_correct_answer(){
    return _correct_answer;
  }
}