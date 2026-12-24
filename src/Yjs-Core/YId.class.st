"
I name one element that somebody inserted in a document: the number of the client that made it, and how many elements that client had made before. No two elements have the same name, whoever made them and in whichever order they arrive.

I never change.

```smalltalk
YId client: 7 clock: 0
```
"
Class {
	#name : 'YId',
	#superclass : 'Object',
	#instVars : [
		'client',
		'clock'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YId class >> client: aClient clock: aClock [

	^ self basicNew setClient: aClient clock: aClock
]

{ #category : 'comparing' }
YId >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	^ self class == anObject class and: [ clock = anObject clock and: [ client = anObject client ] ]
]

{ #category : 'testing' }
YId >> canBeKnownTo: aClient at: aClock [
	"Answer whether an item of aClient with aClock can refer to me. What a client refers to is older."

	^ client ~= aClient or: [ clock < aClock ]
]

{ #category : 'accessing' }
YId >> client [

	^ client
]

{ #category : 'accessing' }
YId >> clock [

	^ clock
]

{ #category : 'comparing' }
YId >> hash [

	^ (client bitXor: clock) hash
]

{ #category : 'accessing' }
YId >> knownTypeIn: aDocument [
	"Answer the type that my item holds, or nil when aDocument does not have it."

	^ (aDocument store itemAt: self) ifNotNil: [ :item | item type ]
]

{ #category : 'integration' }
YId >> missingClientFor: anItem in: aStore [
	"Answer my client if aStore does not have my element yet. What anItem needs of its own client came before it."

	^ (client ~= anItem client and: [ clock >= (aStore clockOf: client) ]) ifTrue: [ client ]
]

{ #category : 'accessing' }
YId >> plus: anInteger [
	"Answer the name of the element that the same client made anInteger later."

	^ self class client: client clock: clock + anInteger
]

{ #category : 'printing' }
YId >> printOn: aStream [

	aStream
		print: client;
		nextPut: $:;
		print: clock
]

{ #category : 'integration' }
YId >> rootIn: aDocument [
	"I name an item, not a root type."

	^ self
]

{ #category : 'initialization' }
YId >> setClient: aClient clock: aClock [

	client := aClient.
	clock := aClock
]

{ #category : 'integration' }
YId >> typeIn: aStore [
	"Answer the type that my item holds, or nil when it holds none any more."

	^ (aStore structAt: self) type
]

{ #category : 'writing' }
YId >> writeParentOn: anEncoder [

	anEncoder
		writeParentIsRoot: false;
		writeLeftId: self
]
