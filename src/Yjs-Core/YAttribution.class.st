"
I tell what a document knows about who wrote or removed something, and how it knows it.

- Who wrote: each element names the `client` that made it, and a YPermanentUserData tells the `labels` of that client.
- Who removed: no element names it, so `client` is nil. The labels are those under which somebody recorded the deletion.

`status` is #known with one label, #unknown without any, and #ambiguous with several. Then `label` is nil: I do not choose one.

```smalltalk
(YAttribution client: 7 labels: #( 'user a' )) explanation. ""'client 7 has the label user a'""
(YAttribution deletionLabels: #( 'user a' 'user b' )) status. ""#ambiguous""
```

A label is what somebody wrote into the document. Even a known one is no proof.
"
Class {
	#name : 'YAttribution',
	#superclass : 'Object',
	#instVars : [
		'client',
		'labels'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YAttribution class >> anyOf: aCollection [
	"Answer who changed something when each of aCollection can have done it."

	| candidates |
	candidates := aCollection asOrderedCollection removeDuplicates.
	candidates ifEmpty: [ ^ self deletionLabels: #(  ) ].
	candidates size = 1 ifTrue: [ ^ candidates first ].
	^ YDoubtfulAttribution new setCandidates: candidates asArray
]

{ #category : 'instance creation' }
YAttribution class >> client: anInteger labels: aCollection [
	"Answer who wrote something: the client is certain, and aCollection holds its labels."

	^ self new setClient: anInteger labels: aCollection asArray
]

{ #category : 'instance creation' }
YAttribution class >> deletionLabels: aCollection [
	"Answer who removed something: only the labels in aCollection tell it."

	^ self new setClient: nil labels: aCollection asArray
]

{ #category : 'comparing' }
YAttribution >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	^ self class = anObject class and: [ client = anObject client and: [ labels = anObject labels ] ]
]

{ #category : 'accessing' }
YAttribution >> candidates [
	"Answer an array with me. When several can have done something, it has one for each: see YDoubtfulAttribution."

	^ { self }
]

{ #category : 'accessing' }
YAttribution >> client [
	"Answer the number of who wrote, or nil when I tell who removed."

	^ client
]

{ #category : 'accessing' }
YAttribution >> explanation [
	"Answer a sentence with the evidence."

	client ifNil: [
			^ self isUnknown
				  ifTrue: [ 'no label recorded the deletion' ]
				  ifFalse: [ 'the deletion is recorded by ' , self name ] ].
	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: 'client ';
				  print: client;
				  nextPutAll: (self isUnknown
						   ifTrue: [ ' has no label' ]
						   ifFalse: [ ' has the label ' , self name ]) ]
]

{ #category : 'comparing' }
YAttribution >> hash [

	^ client hash bitXor: labels hash
]

{ #category : 'testing' }
YAttribution >> isAmbiguous [

	^ labels size > 1
]

{ #category : 'testing' }
YAttribution >> isDeletion [

	^ client isNil
]

{ #category : 'testing' }
YAttribution >> isKnown [

	^ labels size = 1
]

{ #category : 'testing' }
YAttribution >> isUnknown [

	^ labels isEmpty
]

{ #category : 'accessing' }
YAttribution >> label [
	"Answer the only label, or nil."

	^ self isKnown ifTrue: [ labels first ]
]

{ #category : 'accessing' }
YAttribution >> labels [

	^ labels
]

{ #category : 'accessing' }
YAttribution >> name [
	"Answer the labels in one string. Who has two labels is one of them, and what two people removed was removed by both."

	self isUnknown ifTrue: [ ^ client ifNil: [ 'somebody unknown' ] ifNotNil: [ 'client ' , client printString ] ].
	^ String streamContents: [ :stream |
			  labels
				  do: [ :each | stream nextPutAll: each ]
				  separatedBy: [ stream nextPutAll: (client ifNil: [ ' and ' ] ifNotNil: [ ' or ' ]) ] ]
]

{ #category : 'printing' }
YAttribution >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self explanation;
		nextPut: $)
]

{ #category : 'initialization' }
YAttribution >> setClient: anInteger labels: anArray [

	client := anInteger.
	labels := anArray
]

{ #category : 'accessing' }
YAttribution >> status [

	self isKnown ifTrue: [ ^ #known ].
	^ self isUnknown
		  ifTrue: [ #unknown ]
		  ifFalse: [ #ambiguous ]
]
