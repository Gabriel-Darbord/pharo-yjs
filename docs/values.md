# Values and text

A document written in Pharo is read by JavaScript, and the other way round.
These two languages do not have the same objects. The rules here say what
becomes what. What Pharo reads from Yjs, it writes back as the same bytes.

## Values

| In Pharo | In JavaScript | Read again in Pharo |
| --- | --- | --- |
| `nil` | `null` | `nil` |
| `YUndefined default` | `undefined` | `YUndefined default` |
| `true`, `false` | `true`, `false` | the same |
| an integer below 2^53 | a number | an integer |
| a `Float` | a number | a `Float`, or an integer when it has no fraction |
| an integer from 2^53 on, up to 64 bits | a `BigInt` | an integer |
| `YBigInt value: 5` | `5n` | a `YBigInt` |
| a `String`, a `Symbol` | a string | a `String` |
| a `ByteArray` | a `Uint8Array` | a `ByteArray` |
| an `Array`, an `OrderedCollection` | an array | an `Array` |
| a dictionary with strings for keys | an object | an `OrderedDictionary` |
| a shared type, a `YDocument` | the same | the same |

Everything else gives a `YValueError`. This is so for dates, fractions,
characters and sets, because the format has no place for them. Decide with the
other programs how to store them:

- a date as a text, such as `'2026-12-24'`, or as a number of milliseconds;
- a fraction as an array of two numbers, or as a text;
- a character as a text with one character.

More about numbers: JavaScript has one kind of number, so `2.0` and `2` are the
same there, and Pharo reads `2`. Only `-0.0` stays a `Float`. Infinity and `NaN`
can be stored.

The largest integer that is a number is 2^53 - 1, `Number.MAX_SAFE_INTEGER` in
JavaScript. The limit is the same for negative integers.

More about dictionaries: JavaScript puts keys that look like an index first, in
the order of the numbers. This library does the same, or the bytes would be
different. The key `__proto__` is refused, because an object in JavaScript loses
it. When it comes in an update, it is left out, as Yjs does.

**Formatting and embedded objects** travel as JSON. There, `undefined`, bytes,
`BigInt`, `NaN` and infinity are refused, because JSON would change them. JSON
keeps the key `__proto__`, so the value of an attribute and an embedded object can
have it. An attribute itself cannot have that name. Version 2 of the format has no
JSON: Yjs loses the key when it reads such an update, and so does this library.

A value is copied when it enters a document, so a later change of your object
does not reach the document.

## Characters

JavaScript counts a text in UTF-16 units. Most characters are one unit, and an
emoji is two or more. Pharo counts characters. If nobody translated, an emoji
before the cursor would move it.

The translation is at one place, in the shared types:

- **Every message of `YText` counts characters, from 1**, as everything in Pharo
  does. So does the `delta` of an event, and the `index` of a cursor.
- **Inside**, and in the bytes, everything is in units, from 0.
- For a web editor there are messages that count in units: `applyUnitDelta:`,
  and `unitDelta` of an event. Use them when you exchange a delta with
  JavaScript.

```smalltalk
| document text rocket |
document := YDocument new.
text := document getText: 'text'.
rocket := (Character value: 16r1F680) asString.
text add: rocket , ' go'.
text size. "4"
text insert: '!' at: 5.
text string = (rocket , ' go!'). "true"
```

Some signs that look like one are several characters, also in Pharo: a flag, or
an emoji with a colour of the skin. They are counted as Pharo counts them.

JavaScript can cut an emoji in the middle, and then half of it is in the
document. Yjs writes the sign � for each half, and so does this library. In Pharo no index
is inside a character, so the `delta` of an event says that the emoji was deleted,
and that two � were inserted. Applied to the old text, it always gives the new
one. `unitDelta` is as in Yjs, and says nothing about the emoji.

Do not cut an emoji with `applyUnitDelta:`. In one case the copies do not become
the same any more, see [what is promised](convergence.md#what-is-promised).
