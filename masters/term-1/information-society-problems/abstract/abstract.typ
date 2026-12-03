#import "template.typ": abstract
#import "config.typ": course, student, teacher, title

#show: abstract.with(title: title, course: course, student: student, teacher: teacher)

#outline(title: [Содержание], depth: 2)
#pagebreak(weak: true)
#include "chapters/00-introduction.typ"
#include "chapters/01-foundations.typ"
#include "chapters/02-dynamics.typ"
#include "chapters/03-translation.typ"
#include "chapters/99-conclusion.typ"

#pagebreak(weak: true)
#bibliography("bibliography.yaml", title: [Список использованных источников])
