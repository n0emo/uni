#import "../common.typ": *
#import "@preview/cetz:0.5.2": canvas, draw

#let authors = ("Шефнер А.", "Масленников С.Д.")
#set document(author: authors, title: "Исследование дешифраторов")
#show: report.with(number: "5", title: "Исследование дешифраторов", authors: authors)
#show table: it => align(center, it)

#let inputs = ("D1", "D2", "D4", "D8")
#let segments = "abcdefg".clusters()

// Входы D1 D2 D4 D8, выходы DD1 (0–9), сегменты DD2 (a–g).
#let results = (
  ("0000", "1000000000", "1111110"),
  ("1000", "0100000000", "0110000"),
  ("0100", "0010000000", "1101101"),
  ("1100", "0001000000", "1111001"),
  ("0010", "0000100000", "0110011"),
  ("1010", "0000010000", "1011011"),
  ("0110", "0000001000", "1011111"),
  ("1110", "0000000100", "1110000"),
  ("0001", "0000000010", "1111111"),
  ("1001", "0000000001", "1111011"),
)

#let truth-table(dd) = {
  let outputs = if dd == 1 { range(10).map(str) } else { segments }
  table(
    columns: (2.5cm,) + (1.05cm,) * 4 + (0.95cm,) * outputs.len(),
    align: center + horizon,
    inset: (x: 2pt, y: 3pt),
    table.header(
      table.cell(rowspan: 2)[Десятичное \ число],
      table.cell(colspan: 4)[Входы],
      table.cell(colspan: outputs.len())[Выходы DD#dd],
      ..inputs, ..outputs,
    ),
    ..results.enumerate().map(((n, row)) => (
      str(n), ..row.first().clusters(), ..row.at(dd).clusters(),
    )).flatten(),
  )
}

#let label(x, y, body, anchor: "center") = draw.content(
  (x, y), text(size: 10pt, body), anchor: anchor,
)

#let switches(n) = {
  import draw: *
  let levels = results.at(n).first().clusters()
  rect((-5.7, 0), (-1.6, -3.4), stroke: (dash: "dashed", thickness: 0.5pt))
  label(-3.65, -0.34, [Логический уровень])
  for (i, pin) in inputs.enumerate() {
    let y = -0.96 - 0.66 * i
    label(-5.1, y, [SA#(i + 1)])
    for k in (0, 1) {
      let level = y + (k - 0.5) * 0.32
      label(-4.33, level, text(size: 8pt)[#k])
      line((-4.12, level), (-3.54, level))
      circle((-3.5, level), radius: 0.04)
    }
    let offset = if levels.at(i) == "1" { 0.16 } else { -0.16 }
    line((-3.46, y + offset), (-2.96, y), (0, y))
    circle((-2.96, y), radius: 0.045, fill: black)
    label(0.39, y, pin)
  }
}

#let decoder(name, height) = {
  import draw: *
  rect((0, 0), (2.65, -height))
  for x in (0.78, 1.87) { line((x, 0), (x, -height)) }
  label(1.325, -0.34, [DC])
  label(1.325, -height + 0.32, name)
}

#let decimal-scheme = canvas({
  import draw: *
  switches(3)
  decoder("DD1", 4.7)
  for n in range(10) {
    let y = -0.28 - 0.46 * n
    label(2.26, y, [#n])
    line((2.65, y), (3.85, y))
    rect((3.85, y + 0.09), (4.62, y - 0.09))
    line((4.62, y), (6.6, y))
    line((5.15, y + 0.14), (5.15, y - 0.14), (5.42, y), close: true)
    line((5.42, y + 0.14), (5.42, y - 0.14))
    for x in (5.49, 5.69) {
      line((x, y + 0.04), (x + 0.18, y + 0.22), stroke: 0.6pt)
      line((x + 0.1, y + 0.22), (x + 0.18, y + 0.22), (x + 0.18, y + 0.14), stroke: 0.6pt)
    }
    line((6.6, y - 0.14), (6.6, y + 0.14))
  }
})

#let segment-scheme = canvas({
  import draw: *
  let n = 5
  switches(n)
  decoder("DD2", 4.2)
  label(0.39, -3.8, [E])
  line((0, -3.8), (-0.75, -3.8))
  circle((-0.81, -3.8), radius: 0.06)
  label(-1.03, -3.8, [Разрешение индикации], anchor: "east")
  rect((4.7, 0), (8.6, -4.2))
  for (i, pin) in segments.enumerate() {
    let y = -0.42 - 0.56 * i
    label(2.26, y, pin)
    circle((2.73, y), radius: 0.08)
    line((2.81, y), (4.7, y))
    label(5.02, y, pin)
  }
  let states = results.at(n).last().clusters()
  let pen(pin) = if states.at(segments.position(s => s == pin)) == "1" {
    black + 3pt
  } else {
    luma(75%) + 3pt
  }
  for (y, pin) in ((-0.58, "a"), (-2.1, "g"), (-3.62, "d")) {
    line((6.16, y), (7.5, y), stroke: pen(pin))
    label(6.83, y + if pin == "d" { -0.29 } else { 0.29 }, pin)
  }
  for (x, dx, top, bottom) in (
    (6.04, -0.32, "f", "e"),
    (7.62, 0.32, "b", "c"),
  ) {
    line((x, -0.7), (x, -1.98), stroke: pen(top))
    line((x, -2.22), (x, -3.5), stroke: pen(bottom))
    label(x + dx, -1.34, top)
    label(x + dx, -2.86, bottom)
  }
})

// Видимая область оригинала 2560 × 1920: два подключённых модуля стенда.
#let stand = {
  let pixel = 16cm / 930
  block(width: 930 * pixel, height: 620 * pixel, clip: true)[
    #place(top + left, dx: -1020 * pixel, dy: -130 * pixel,
      image("stand.png", width: 2560 * pixel, height: 1920 * pixel, alt: "Подключение DD2 к тумблерам SA1–SA4. На индикаторе цифра 5."),
    )
  ]
}

= Цель работы

Проверить, как по четырёхразрядному двоичному коду дешифратор DD1 активирует один из десяти
выходов, а дешифратор DD2 управляет семисегментным индикатором.

= Задание

Составить таблицы истинности DD1 и DD2 для цифр от 0 до 9 и сравнить результаты опытов
с расчётом (работа №~6, с.~40–44 методических указаний).

= Ход работы

== Проверка десятичного дешифратора DD1

В обеих таблицах входы перечислены от младшего разряда к старшему. В столбце
«Десятичное число» указано значение #box[$n = "D1" + 2 dot "D2" + 4 dot "D4" + 8 dot "D8"$].
При #box[(D1, D2, D4, D8) = (1, 1, 0, 0)] получаем $n = 1 + 2 = 3$.

Десять кодов задавали тумблерами блока «Логический уровень» модуля «Мультиплексоры».
Состояния выходов DD1 определяли по светодиодам (рисунок~@decimal-scheme).

#figure(
  caption: [Схема проверки DD1 при (D1, D2, D4, D8) = (1, 1, 0, 0), $n = 3$],
  decimal-scheme,
) <decimal-scheme>

#figure(
  caption: [Таблица истинности десятичного дешифратора DD1],
  truth-table(1),
) <decimal-table>

В каждой строке таблицы~@decimal-table единица стоит только в столбце с номером $n$.
Остальные девять выходов имеют низкий уровень. Все 100 значений совпали с расчётом.

#pagebreak(weak: true)
== Проверка дешифратора DD2 с семисегментным индикатором

На входы DD2 подавали те же десять кодов, что и на DD1. Каждому выходу DD2 соответствует
один сегмент индикатора (рисунок~@segment-scheme). Горизонтальные сегменты сверху вниз
обозначены буквами a, g, d. Слева расположены f и e, справа --- b и c.
При #box[(D1, D2, D4, D8) = (1, 0, 1, 0)] получаем $n = 1 + 4 = 5$. На схеме чёрным
выделены светящиеся сегменты a, c, d, f и g.

#figure(
  caption: [Схема проверки DD2 и обозначения сегментов при $n = 5$],
  segment-scheme,
) <segment-scheme>

В таблице~@segment-table единица обозначает включённый сегмент, нуль --- погашенный.
Эти обозначения описывают свечение сегментов и не зависят от полярности выходов DD2.

#figure(
  caption: [Таблица истинности DD2 в порядке сегментов a, b, c, d, e, f, g],
  truth-table(2),
) <segment-table>

Для цифры 1 горят только два правых сегмента b и c. У цифры 7 к ним добавляется верхний
сегмент a. Цифры 0 и 8 различаются только средним сегментом g.

#pagebreak(weak: true)
На фотографии стенда (рисунок~@stand) зелёные провода соединяют выходы SA1–SA4 модуля
«Мультиплексоры» со входами D1, D2, D4 и D8 дешифратора DD2. Чёрный провод соединяет
общие точки модулей.

#figure(
  caption: [Проверка DD2 на стенде. На индикаторе цифра 5],
  stand,
) <stand>

На модуле «Мультиплексоры» горят светодиоды SA1 и SA3. Они соответствуют разрядам с весами
1 и 4. На индикаторе видна цифра 5. У неё погашены верхний правый сегмент b и нижний
левый сегмент e. В порядке от a до g получаем 1011011, что совпадает со строкой
для числа 5 в таблице~@segment-table.

Сравнение с начертаниями всех десяти цифр показало совпадение по каждому из 70 состояний
сегментов.

= Выводы

На всех десяти проверенных кодах результаты совпали с таблицами истинности. Дешифратор DD1
выбирал один выход с номером, равным значению входного кода, а DD2 включал комбинацию сегментов
для соответствующей цифры. Для кодов цифр от 0 до 9 оба дешифратора работают правильно.
