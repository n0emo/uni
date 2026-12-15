#import "@local/pgups:0.1.0": config-course, config-student, config-teacher

#let title = "Baursak: A Lua-Powered Task Runner"
#let author = "Albert Shefner"
#let course = config-course(
  faculty: "Automation and Intelligent Technologies",
  department: "Russian and Foreign Languages",
  discipline: "Foreign Language",
  year: 2026,
)
#let student = config-student(name: "A. Shefner", group: "ISM-610")
#let teacher = config-teacher(
  name: "Elena A. Yashkina",
  post: [PhD in Philology, Associate Professor \ Dept. of Russian and Foreign Languages],
)
