import '../models/subject_offering.dart';
import 'academic_catalog.dart';

const _algorithms = [
  'Analyze running time and space usage. Use asymptotic notation to compare growth rates. Solve recurrence relations for divide-and-conquer algorithms.',
  'Study merge sort, quicksort and binary search as examples of divide and conquer. Use greedy strategies for activity selection and minimum spanning trees.',
  'Formulate dynamic programming solutions using overlapping subproblems and optimal substructure. Work through matrix-chain multiplication and the 0/1 knapsack problem.',
  'Use backtracking to solve the N-queens problem. Introduce P, NP and NP-completeness, and practice reasoning about polynomial-time reductions.',
];

final subjectOfferings = [
  SubjectOffering(
    id: 'dtu-cse-s4-daa',
    subject: subjects[0],
    institution: 'DTU',
    branch: 'Computer Science',
    semester: 4,
    syllabus: _algorithms,
  ),
  SubjectOffering(
    id: 'nsut-cse-s4-daa',
    subject: subjects[0],
    institution: 'NSUT',
    branch: 'Computer Science',
    semester: 4,
    syllabus: _algorithms,
    hasLab: true,
  ),
  SubjectOffering(
    id: 'dtu-cse-s4-dbms',
    subject: subjects[1],
    institution: 'DTU',
    branch: 'Computer Science',
    semester: 4,
    hasLab: true,
    syllabus: const [
      'Compare database systems with file-based storage. Model entities, attributes, relationships and constraints using entity–relationship diagrams.',
      'Translate an entity–relationship diagram into relational tables. Use relational algebra and SQL to filter, join and aggregate data.',
      'Identify functional dependencies and candidate keys. Decompose relations into normal forms and reason about lossless joins.',
      'Explain transaction properties, concurrency control and recovery. Compare indexes for common query and update workloads.',
    ],
  ),
  SubjectOffering(
    id: 'iiitd-cse-s5-cn',
    subject: subjects[2],
    institution: 'IIIT Delhi',
    branch: 'Computer Science',
    semester: 5,
    syllabus: const [
      'Describe network layering and encapsulation. Compare packet switching and circuit switching, and calculate transmission and propagation delay.',
      'Study framing, error detection and medium access. Explain Ethernet switching and address learning.',
      'Work with IPv4 addressing and subnetting. Compare forwarding with routing and explain shortest-path routing.',
      'Compare TCP and UDP. Describe reliable delivery, flow control and congestion control, and explain how DNS and HTTP use the transport layer.',
    ],
  ),
  SubjectOffering(
    id: 'igdtuw-it-s5-os',
    subject: subjects[3],
    institution: 'IGDTUW',
    branch: 'Information Technology',
    semester: 5,
    syllabus: const [
      'Describe operating-system services, system calls, processes and threads. Compare CPU scheduling policies using waiting and turnaround times.',
      'Explain race conditions and critical sections. Use mutexes and semaphores for synchronization and study the conditions for deadlock.',
      'Compare paging and segmentation. Explain virtual memory, page faults and page replacement policies.',
      'Describe file allocation, directory structures and disk scheduling. Explain access permissions and the role of the buffer cache.',
    ],
  ),
];
