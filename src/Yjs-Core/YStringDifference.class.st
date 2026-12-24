"
I find the one part in which two texts differ, between a beginning and an end that are the same.

```smalltalk
| difference |
difference := YStringDifference from: 'Hello world' to: 'Hello big world'.
difference start. ""7""
difference inserted. ""'big '""
difference isAnythingRemoved. ""false""
```

"
Class {
	#name : 'YStringDifference',
	#superclass : 'Object',
	#instVars : [
		'old',
		'new',
		'start',
		'oldEnd',
		'newEnd'
	],
	#category : 'Yjs-Core-Text',
	#package : 'Yjs-Core',
	#tag : 'Text'
}

{ #category : 'instance creation' }
YStringDifference class >> from: aString to: anotherString [

	^ self new setOld: aString new: anotherString
]

{ #category : 'accessing' }
YStringDifference >> end [
	"Answer the index of the last character of the old text that is no more in the new one."

	^ oldEnd
]

{ #category : 'accessing' }
YStringDifference >> inserted [

	^ new copyFrom: start to: newEnd
]

{ #category : 'testing' }
YStringDifference >> isAnythingRemoved [

	^ oldEnd >= start
]

{ #category : 'initialization' }
YStringDifference >> setOld: aString new: anotherString [

	old := aString.
	new := anotherString.
	start := 1.
	oldEnd := old size.
	newEnd := new size.
	self
		skipSameBeginning;
		skipSameEnd
]

{ #category : 'private' }
YStringDifference >> skipSameBeginning [

	[ start <= (oldEnd min: newEnd) and: [ (old at: start) = (new at: start) ] ] whileTrue: [ start := start + 1 ]
]

{ #category : 'private' }
YStringDifference >> skipSameEnd [

	[ start <= (oldEnd min: newEnd) and: [ (old at: oldEnd) = (new at: newEnd) ] ] whileTrue: [
			oldEnd := oldEnd - 1.
			newEnd := newEnd - 1 ]
]

{ #category : 'accessing' }
YStringDifference >> start [
	"Answer the index of the first character that differs."

	^ start
]
