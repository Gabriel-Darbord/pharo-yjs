"
I am what a document holds for one label of a YPermanentUserData: a YMap with two YArrays. `ids` has the numbers of the clients, and `ds` a YDeleteSet in bytes for each recorded deletion.

```smalltalk
| document record |
document := YDocument new.
record := YUserRecord from: ((document getMap: 'users') at: 'user a' put: YUserRecord newMap).
record addClient: 7.
record clients. ""#(7)""
```

`deleted` is one YDeleteSet of all that whoever reads me has noted with noteDeletions:.

Others write into the document too. What is no number and no deletion is left out.

Reference: `PermanentUserData.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUserRecord',
	#superclass : 'Object',
	#instVars : [
		'map',
		'ids',
		'deletions',
		'deleted',
		'isCompact',
		'isGone'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YUserRecord class >> from: anObject [
	"Answer a record for what somebody stored under a label, or nil when it is something else."

	| ids deletions |
	anObject class = YMap ifFalse: [ ^ nil ].
	ids := anObject at: 'ids' ifAbsent: [ nil ].
	deletions := anObject at: 'ds' ifAbsent: [ nil ].
	({
		 ids.
		 deletions } allSatisfy: [ :each | each class = YArray ]) ifFalse: [ ^ nil ].
	^ self new setMap: anObject ids: ids deletions: deletions
]

{ #category : 'instance creation' }
YUserRecord class >> newMap [
	"Answer an empty record that can be put into a document."

	^ YMap new
		  at: 'ids' put: YArray new;
		  at: 'ds' put: YArray new;
		  yourself
]

{ #category : 'writing' }
YUserRecord >> addClient: anInteger [

	ids add: anInteger
]

{ #category : 'writing' }
YUserRecord >> addDeletions: aDeleteSet [

	deletions add: aDeleteSet asBytes
]

{ #category : 'initialization' }
YUserRecord >> beGone [

	isGone := true
]

{ #category : 'accessing' }
YUserRecord >> clients [
	"Answer the numbers of the clients that belong to the label."

	^ self clientsIn: ids
]

{ #category : 'private' }
YUserRecord >> clientsAddedIn: anEvent [
	"Several can come at once. Answer them in the order of the array, as this is the order in which a record that replaces me gets them, in Yjs too."

	| added |
	added := self clientsIn: (self valuesAddedIn: anEvent).
	^ added size < 2
		  ifTrue: [ added ]
		  ifFalse: [ self clients select: [ :each | added includes: each ] ]
]

{ #category : 'private' }
YUserRecord >> clientsIn: aCollection [

	^ aCollection asArray select: [ :each | each isInteger ]
]

{ #category : 'accessing' }
YUserRecord >> deleteSets [
	"Answer a YDeleteSet for each recorded deletion."

	^ self deleteSetsIn: deletions
]

{ #category : 'private' }
YUserRecord >> deleteSetsIn: aCollection [
	"What cannot be read is left out, as one wrong entry must not hide the others."

	^ Array streamContents: [ :stream |
			  aCollection do: [ :each |
					  each class = ByteArray ifTrue: [
							  [ stream nextPut: (YDeleteSet fromBytes: each) ]
								  on: YDecodeError
								  do: [ :error | error return ] ] ] ]
]

{ #category : 'accessing' }
YUserRecord >> deleted [
	"Answer a YDeleteSet of all that was noted. The ranges are sorted only when somebody asks, as many can arrive before."

	isCompact ifFalse: [
			deleted compact.
			isCompact := true ].
	^ deleted
]

{ #category : 'initialization' }
YUserRecord >> initialize [

	super initialize.
	deleted := YDeleteSet new.
	isCompact := true.
	isGone := false
]

{ #category : 'testing' }
YUserRecord >> isGone [
	"Answer whether the document has nothing under my label any more. It can come back: when somebody replaced me, my deletion can arrive before the new record does."

	^ isGone
]

{ #category : 'accessing' }
YUserRecord >> map [

	^ map
]

{ #category : 'adding' }
YUserRecord >> noteDeletions: aCollection [
	"aCollection holds delete sets."

	aCollection do: [ :each | deleted addAll: each ].
	isCompact := isCompact and: [ aCollection isEmpty ]
]

{ #category : 'initialization' }
YUserRecord >> setMap: aMap ids: anArray deletions: anotherArray [

	map := aMap.
	ids := anArray.
	deletions := anotherArray
]

{ #category : 'observing' }
YUserRecord >> stopTelling: anObject [

	ids stopTelling: anObject.
	deletions stopTelling: anObject
]

{ #category : 'private' }
YUserRecord >> valuesAddedIn: anEvent [
	"Ask the transaction and not the event, which walks through the whole array each time."

	^ Array streamContents: [ :stream |
			  anEvent transaction addedStructsDo: [ :each |
				  (each isItem and: [ each isDeleted not and: [ each parent == anEvent target ] ]) ifTrue: [
					  stream nextPutAll: each content values ] ] ]
]

{ #category : 'observing' }
YUserRecord >> whenClientsAddedDo: aBlock for: anObject [
	"Evaluate aBlock with the numbers of the clients that came. The subscription belongs to anObject."

	ids whenChangedDo: [ :event | aBlock value: (self clientsAddedIn: event) ] for: anObject
]

{ #category : 'observing' }
YUserRecord >> whenDeletionsAddedDo: aBlock for: anObject [
	"Evaluate aBlock with the delete sets that came. The subscription belongs to anObject."

	deletions whenChangedDo: [ :event | aBlock value: (self deleteSetsIn: (self valuesAddedIn: event)) ] for: anObject
]
