import '../models/subject.dart';

const institutions = <String, List<String>>{
  'DTU': [
    'Computer Science',
    'Information Technology',
    'Electronics',
    'Mechanical',
  ],
  'NSUT': [
    'Computer Science',
    'Information Technology',
    'Electronics',
    'Instrumentation',
  ],
  'IIIT Delhi': ['Computer Science', 'Computer Science and AI', 'Electronics'],
  'IGDTUW': [
    'Computer Science',
    'Information Technology',
    'Mechanical and Automation',
  ],
  'GGSIPU': [
    'Computer Science',
    'Information Technology',
    'Electronics',
    'Electrical',
  ],
};

const subjects = [
  Subject('DAA', 'Design and Analysis of Algorithms', ['algorithms', 'ada']),
  Subject('DBMS', 'Database Management Systems', ['db', 'database', 'sql']),
  Subject('CN', 'Computer Networks', ['networking', 'networks']),
  Subject('OS', 'Operating Systems', ['operating system']),
];
