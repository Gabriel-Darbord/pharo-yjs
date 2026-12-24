"
I am signalled when an object cannot be part of a document, because the format has no place for it. A date and a fraction are examples: store them as a text or as a number.

```smalltalk
[ (YDocument new getMap: 'm') at: 'when' put: Date today ] on: YValueError do: [ :error | error class ]. ""YValueError""
```
"
Class {
	#name : 'YValueError',
	#superclass : 'YError',
	#category : 'Yjs-Core-Errors',
	#package : 'Yjs-Core',
	#tag : 'Errors'
}
