import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/io_client.dart';

final httpClient = IOClient(
  HttpClient()
    ..badCertificateCallback = (X509Certificate cert, String host, int port) =>
        true,
);

Future<List<Map<String, dynamic>>> fetchPatients() async {
  final response = await httpClient.get(
    Uri.parse('https://portal.acs.pub.ro/ehealth/unsecured/patients'),
  );
  if (response.statusCode == 200) {
    var data = jsonDecode(response.body);
    List<Map<String, dynamic>> patients = [];
    for (var entry in data['entry']) {
      patients.add(entry['resource']);
    }
    return patients;
  } else {
    throw Exception('Failed to load patients');
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Patient List',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // TRY THIS: Try running your application with "flutter run". You'll see
        // the application has a purple toolbar. Then, without quitting the app,
        // try changing the seedColor in the colorScheme below to Colors.green
        // and then invoke "hot reload" (save your changes or press the "hot
        // reload" button in a Flutter-supported IDE, or press "r" if you used
        // the command line to start the app).
        //
        // Notice that the counter didn't reset back to zero; the application
        // state is not lost during the reload. To reset the state, use hot
        // restart instead.
        //
        // This works for code too, not just values: Most code changes can be
        // tested with just a hot reload.
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Patient List'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Map<String, dynamic>> _patients = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    try {
      var patients = await fetchPatients();
      setState(() {
        _patients = patients;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _editPatient(int index) {
    var patient = _patients[index];
    var name = patient['name'][0];
    var givenController = TextEditingController(text: name['given'].join(' '));
    var familyController = TextEditingController(text: name['family']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: givenController,
              decoration: const InputDecoration(labelText: 'First Name'),
            ),
            TextField(
              controller: familyController,
              decoration: const InputDecoration(labelText: 'Surname'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _updatePatient(
              index,
              givenController.text,
              familyController.text,
              context,
            ),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _updatePatient(
    int index,
    String given,
    String family,
    BuildContext dialogContext,
  ) async {
    var patient = _patients[index];
    patient['name'][0]['given'] = [given];
    patient['name'][0]['family'] = family;

    final response = await httpClient.put(
      Uri.parse(
        'https://portal.acs.pub.ro/ehealth/unsecured/patients/${patient['id']}',
      ),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(patient),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      setState(() {
        _patients[index] = patient;
      });
      Navigator.pop(dialogContext);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Update failed')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(body: Center(child: Text('Error: $_error')));
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: ListView.builder(
        itemCount: _patients.length,
        itemBuilder: (context, index) {
          var patient = _patients[index];
          var name = patient['name'][0];
          var given = name['given'].join(' ');
          var family = name['family'];
          return ListTile(
            title: Text('$given $family'),
            onTap: () => _editPatient(index),
          );
        },
      ),
    );
  }
}
