import 'package:socialu/models/event.dart';

/// Example events for UI work that does not rely on the live backend.
List<Event> mockEvents = [
  Event(
    id: 1,
    subject: "Bokklubb",
    description: "Läsa böcker tillsammans",
    location: "Vallavägen 2B",
    date: "2026-05-12",
    startTime: "12:00",
    endTime: "13:00",
    creatorId: 1,
  ),
  Event(
    id: 2,
    subject: "Grillning",
    description: "Grilla tillsammans i parken",
    location: "Ryd",
    date: "2026-05-12",
    startTime: "17:00",
    endTime: "18:00",
    creatorId: 2,
  ),
  Event(
    id: 3,
    subject: "Bada",
    description: "Badande i poolen",
    location: "Roxen",
    date: "2026-07-14",
    startTime: "15:00",
    endTime: "18:00",
    creatorId: 2,
  ),
  Event(
    id: 4,
    subject: "Konsert",
    description: "Se live musik",
    location: "Konserthuset",
    date: "2026-05-09",
    startTime: "19:00",
    endTime: "21:00",
    creatorId: 1,
  ),
];
