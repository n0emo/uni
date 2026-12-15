#import "@preview/touying:0.7.4": *
#import themes.university: *
#import "config.typ": author, student, teacher, title
#import "notes.typ": notes

#set document(title: title, author: author)
#set text(lang: "ru")
#show: university-theme.with(
  aspect-ratio: "4-3",
  config-info(
    subtitle: title,
    author: author,
    short-title: [Доклад],
    date: none,
    institution: [
      Петербургский государственный университет путей сообщения \
      Императора Александра I
    ],
    logo: image("assets/pgups.png", height: 54pt),
  ),
  footer-c: self => context [#here().page() / #notes.len()],
  progress-bar: true,
)

#title-slide(
  authors: (
    [Студент #student.group \ #author],
    [Преподаватель: #teacher.name \ #text(size: 0.85em)[#teacher.post]],
  ),
)
#speaker-note(notes.at(0).body)

== #notes.at(1).title

Содержание слайда (заполнить).
#speaker-note(notes.at(1).body)
