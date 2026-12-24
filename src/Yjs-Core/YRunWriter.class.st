"
I write a column of numbers in few bytes: equal numbers in a row are written once, with their count. Version 2 of the format keeps a column for each kind of number, such as all the lengths. My subclasses differ in what they take for a run.

```smalltalk
| writer |
writer := YUintRunWriter new.
3 timesRepeat: [ writer nextPut: 3 ].
writer contents. ""#[67 1]""
```
"
Class {
	#name : 'YRunWriter',
	#superclass : 'Object',
	#instVars : [
		'writer',
		'value',
		'count'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'accessing' }
YRunWriter >> contents [
	"Answer the bytes. No number can be added afterwards."

	self writeRun.
	^ writer contents
]

{ #category : 'private' }
YRunWriter >> continuesWith: anInteger [
	"Answer whether anInteger belongs to the current run."

	^ value = anInteger
]

{ #category : 'initialization' }
YRunWriter >> initialize [

	super initialize.
	writer := YWriter new.
	value := 0.
	count := 0
]

{ #category : 'writing' }
YRunWriter >> nextPut: anInteger [

	(self continuesWith: anInteger)
		ifTrue: [ count := count + 1 ]
		ifFalse: [
				self
					writeRun;
					startRun: anInteger.
				count := 1 ].
	value := anInteger
]

{ #category : 'private' }
YRunWriter >> startRun: anInteger [
	"A new run begins with anInteger. The number before it is still in `value`."

	
]

{ #category : 'private' }
YRunWriter >> writeRun [
	"Write the current run, which is complete."

	self subclassResponsibility
]
