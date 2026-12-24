"
I am signalled when bytes are not what they should be: they end too early, a number is out of range, a text is not UTF-8, or an update describes a document that cannot exist. The document that was to receive the bytes is not changed.

```smalltalk
[ (YReader on: #[ 200 ]) readUint ] on: YDecodeError do: [ :error | error messageText ]. ""'The bytes end too early'""
```
"
Class {
	#name : 'YDecodeError',
	#superclass : 'YError',
	#category : 'Yjs-Core-Errors',
	#package : 'Yjs-Core',
	#tag : 'Errors'
}
