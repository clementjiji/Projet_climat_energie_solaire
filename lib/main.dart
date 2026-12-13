import 'package:flutter/material.dart';
//pour utiliser les widgets de Flutter

import 'pages/accueil_page.dart'; //notre propre page d'accueil de l'application

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Climat et énergie solaire',
      debugShowCheckedModeBanner: false, //suppression de DEBUG
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green), //seedColor définit la couleur principale de l'app
      ),
      home: const AccueilPage(), //notre propre interface d'accueil de l'app
    );
  }
}
