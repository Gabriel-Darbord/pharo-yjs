"
I am one change that a copy made itself, for a YJudgeFormattingLog. `values` has the new value of each attribute that another one had before, for each element that was there already, and all attributes of the new elements. `before` has the attributes of the elements before me. `seen` is the state from which the copy did it, and `update` is what it sent then.

`labels` are those under which the copy records what it deletes. There are none when it is not sure that it records this change.
"
Class {
	#name : 'YJudgeFormattingChange',
	#superclass : 'Object',
	#instVars : [
		'client',
		'labels',
		'seen',
		'update',
		'values',
		'before'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'initialization' }
YJudgeFormattingChange >> before: aDictionary [
	"aDictionary has the attributes of each element before me."

	before := aDictionary
]

{ #category : 'accessing' }
YJudgeFormattingChange >> client [

	^ client
]

{ #category : 'accessing' }
YJudgeFormattingChange >> elementsWith: aString in: aKey [
	"Answer the elements to whose attribute I gave aString, each as an array of the client and the clock."

	^ (values associations select: [ :each | each key third = aKey and: [ each value = aString ] ]) collect: [ :each |
		  each key allButLast ]
]

{ #category : 'testing' }
YJudgeFormattingChange >> found: anId [
	"Answer whether the text had the element before me."

	^ before includesKey: anId
]

{ #category : 'testing' }
YJudgeFormattingChange >> found: aString at: anElement [
	"Answer whether the attribute of the element had this value already."

	^ (self found: anElement allButLast) and: [
		  ((before at: anElement allButLast) at: anElement last ifAbsent: [ 'null' ]) = aString ]
]

{ #category : 'testing' }
YJudgeFormattingChange >> isIn: aSnapshot [

	^ aSnapshot containsAllOf: update
]

{ #category : 'testing' }
YJudgeFormattingChange >> knew: anElement [
	"Answer whether the element had come before I was made."

	^ (seen stateVector clockOf: anElement first) > anElement second
]

{ #category : 'accessing' }
YJudgeFormattingChange >> labels [

	^ labels
]

{ #category : 'testing' }
YJudgeFormattingChange >> saw: aChange [

	^ aChange isIn: seen
]

{ #category : 'initialization' }
YJudgeFormattingChange >> setClient: anInteger labels: aCollection seen: aSnapshot update: anUpdate values: aDictionary [

	client := anInteger.
	labels := aCollection.
	seen := aSnapshot.
	update := anUpdate.
	values := aDictionary
]

{ #category : 'accessing' }
YJudgeFormattingChange >> valueAt: anArray [
	"Answer the value that I gave to an element, or nil. anArray has the client and the clock of the element, and the attribute."

	^ values at: anArray ifAbsent: [ nil ]
]
