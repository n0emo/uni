#import "@local/pgups:0.1.0": *

#let blank = "____________________"

#show: internship-report.with(
  course: config-course(
    faculty: "Автоматизация и интеллектуальные технологии",
    department: "Информационные и вычислительные системы",
    discipline: none,
    speciality: blank,
    profile: blank,
    year: 2026,
  ),
  student: config-student(name: "А. Шефнер", group: "ИСМ-610"),
  teacher: config-teacher(name: blank, post: blank),
  internship: config-internship(title: blank, code: "________", year: 2026),
)
