"
I am the superclass of the errors that this library signals on purpose. Handle me to catch them all.

```smalltalk
[ YDocument new applyUpdate: #[ 255 ] ] on: YError do: [ :error | error messageText ]. ""'The bytes end too early'""
```
"
Class {
	#name : 'YError',
	#superclass : 'Error',
	#category : 'Yjs-Core-Errors',
	#package : 'Yjs-Core',
	#tag : 'Errors'
}
