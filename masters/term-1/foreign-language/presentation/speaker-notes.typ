#import "config.typ": author, title
#import "notes.typ": notes

#set document(title: [Speaker notes. #title], author: author)
#set page(paper: "a4", margin: (x: 22mm, y: 19mm), numbering: "1")
#set text(font: "Times New Roman", size: 16pt, lang: "en")
#set par(leading: 0.58em)
#set heading(numbering: none)

= Speaker notes
#title \
Approximate duration with pauses: 6 minutes (11 slides).

#for (i, note) in notes.enumerate() {
  block(breakable: false)[
    #heading(level: 2)[Slide #(i + 1). #note.title]
    #text(size: 13pt, fill: luma(32%))[#note.time]
    #parbreak()
    #show strong: it => highlight(fill: rgb("#ffea77"), it.body)
    #note.body
  ]
}
