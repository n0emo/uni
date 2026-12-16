#import "@local/pgups:0.1.0": *

#let brigade = (
  "Шефнер А.",
  "Масленников С.Д.",
  "Ахмедов Х.А.",
  "Егупов Н.М.",
  "Кот Н.Д.",
)

// Title page stacks the names, the assessment sheet lists them in one line
#let student(names) = context if here().page() == 1 {
  names.join(linebreak())
} else {
  names.join(", ")
}

#let report(
  title: placeholder("title"),
  number: placeholder("number"),
  authors: brigade,
  content,
) = laboratory-work(
  course: config-course(
    faculty: "Автоматизация и интеллектуальные технологии",
    department: "Информационные и вычислительные системы",
    discipline: "Микроэлектронные системы управления",
    year: 2026,
  ),
  student: config-student(
    name: student(authors),
    group: "ИСМ-610",
  ),
  teacher: config-teacher(
    name: "Ю.В. Иванов",
    post: [асс.],
  ),
  lab: config-lab(
    number: number,
    title: title,
  ),
  content,
)
