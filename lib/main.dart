import 'package:flutter/material.dart';
import 'package:quiz_game/data_base_query.dart';
import 'package:quiz_game/quiz.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Demo Quiz',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black87),
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int score = 0;
  List<Quiz> quiz = [];
  late DataBaseQuery db;
  int index_question = 0;

  bool isLoading = true;

  @override
  void initState() {
    _init_quiz();
    super.initState();
  }

  void _init_quiz() async {
    db = await DataBaseQuery.create();
    quiz = db.int_quiz();

    setState(() {
      isLoading = false;
    });
  }

  void reset_quiz_question() {
    quiz = db.int_quiz();
    setState(() {
       isLoading = false;
    });
  }

  void check_answer(bool answer) {
    if (quiz[index_question].get_correct_answer() == answer) {
      score++;
      print('Thats right! Score: $score');
    } else {
      print(
        'Incorrect. The correct answer was: ${quiz[index_question].get_correct_answer()}',
      );
    }
    setState(() {
      index_question++;
    });
  }

  void restart() async{
    setState(() {
      score = 0;
      isLoading = true;
      index_question = 0;
      quiz.clear();
    });
  
    reset_quiz_question();
  }

  Widget buildQuetionUI(Quiz currentQuiz) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Text(
            currentQuiz.get_question(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(height: 50),

        // button TRUE/FALSE
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            //TRUE
            TextButton(
              style: TextButton.styleFrom(
                side: BorderSide(color: Colors.green, width: 2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              ),
              onPressed: () => check_answer(true),
              child: Text(
                "TRUE",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(width: 20),
            //FALSE
            TextButton(
              style: TextButton.styleFrom(
                side: BorderSide(color: Colors.red, width: 2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
              ),
              onPressed: () => check_answer(false),
              child: Text(
                "FALSE",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // display method
  @override
  Widget build(BuildContext context) {
    Widget content;

    if (isLoading) {
      content = Center(child: CircularProgressIndicator(color: Colors.white));
    } else if (index_question < quiz.length) {
      content = buildQuetionUI(quiz[index_question]);
    } else {
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '🎉 Quiz completed! 🎉',
            style: TextStyle(
              fontSize: 30,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20),
          Text(
            'Your final score: $score / ${quiz.length}',
            style: TextStyle(fontSize: 25, color: Colors.white),
          ),
          TextButton(
            style: TextButton.styleFrom(
              side: BorderSide(color: Colors.white, width: 2),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            ),
            onPressed:restart,
            child: Text(
              "RESTART",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.black87,
      body: Center(child: content),
      bottomNavigationBar: isLoading || index_question >= quiz.length
          ? null
          : Container(
              padding: EdgeInsets.all(15),
              color: Colors.black,
              child: Text(
                'Question ${index_question + 1} з ${quiz.length} | Score: $score',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ),
    );
  }
}
