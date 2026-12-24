"
I read a column that a YRunWriter wrote, one number at a time.

```smalltalk
(YUintRunReader on: (YReader on: #[ 67 1 ])) next. ""3""
```
"
Class {
	#name : 'YRunReader',
	#superclass : 'Object',
	#instVars : [
		'reader',
		'value',
		'count'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'instance creation' }
YRunReader class >> on: aReader [

	^ self new setReader: aReader
]

{ #category : 'initialization' }
YRunReader >> initialize [

	super initialize.
	value := 0.
	count := 0
]

{ #category : 'reading' }
YRunReader >> next [

	count = 0 ifTrue: [ self readRun ].
	count := count - 1.
	^ value
]

{ #category : 'private' }
YRunReader >> readRun [
	"Read the value of the next run and its count."

	self subclassResponsibility
]

{ #category : 'initialization' }
YRunReader >> setReader: aReader [

	reader := aReader
]
