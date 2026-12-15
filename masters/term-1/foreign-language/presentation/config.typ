#import "@local/pgups:0.1.0": config-course, config-student, config-teacher

#let title = [Тема доклада (заполнить)]
#let author = "Шефнер Альберт"
#let course = config-course(
  faculty: "Автоматизация и интеллектуальные технологии",
  department: "Иностранные языки (заполнить)",
  discipline: "Иностранный язык",
  year: 2026,
)
#let student = config-student(name: "А. Шефнер", group: "ИСМ-610")
#let teacher = config-teacher(name: "И. О. Фамилия (заполнить)", post: [должность (заполнить)])
