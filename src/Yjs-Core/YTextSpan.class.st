"
I am a piece of a YTextComparison: elements that one client wrote in a row, and that had the same fate between two revisions.

- `kind` is #added, #removed or #kept.
- `content` is a string, an embedded object or a shared type. It is nil when the content was collected: see `isLost`.
- `positionBefore` and `positionAfter` are where I begin in the older and in the newer text. When I am not in one of them, it is where I would stand. A position counts characters, from 1. It is nil behind something that was lost, as nobody knows how many characters that had.
- `attributesBefore` and `attributesAfter` are the formatting in both texts. The one in which I am not is nil, and so is one that is not known.
- `insertion` tells who wrote me, and `deletion` who removed me. It is nil when nobody did.
- `formatting` tells for each attribute that changed who did it.
- `id` and `length` name my elements in the document, which count UTF-16 units.
"
Class {
	#name : 'YTextSpan',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'id',
		'length',
		'content',
		'positionBefore',
		'positionAfter',
		'attributesBefore',
		'attributesAfter',
		'insertion',
		'deletion',
		'formatting',
		'isLost'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YTextSpan class >> kind: aSymbol id: anId length: anInteger content: anObject [

	^ self new
		  setKind: aSymbol
		  id: anId
		  length: anInteger
		  content: anObject
]

{ #category : 'accessing' }
YTextSpan >> attributesAfter [

	^ attributesAfter
]

{ #category : 'accessing' }
YTextSpan >> attributesBefore [

	^ attributesBefore
]

{ #category : 'joining' }
YTextSpan >> canJoin: aSpan [
	"Answer whether aSpan goes on where I end, with nothing else to tell."

	^ kind = aSpan kind and: [
			  id client = aSpan id client and: [
				  self endClock = aSpan id clock and: [ self isText and: [ aSpan isText and: [ self hasSameEvidenceAs: aSpan ] ] ] ] ]
]

{ #category : 'accessing' }
YTextSpan >> content [

	^ content
]

{ #category : 'accessing' }
YTextSpan >> deletion [

	^ deletion
]

{ #category : 'accessing' }
YTextSpan >> deletion: anAttribution [

	deletion := anAttribution
]

{ #category : 'printing' }
YTextSpan >> describeContentOn: aStream [

	self isLost ifFalse: [ ^ aStream print: content ].
	aStream
		print: length;
		nextPutAll: ' collected elements'
]

{ #category : 'printing' }
YTextSpan >> describeOn: aStream [
	"Write one line for a reader."

	aStream nextPutAll: (self isFormatted
			 ifTrue: [ 'formatted' ]
			 ifFalse: [ kind ]).
	self place ifNotNil: [ :place |
			aStream
				nextPutAll: ' at ';
				print: place ].
	self describePeopleOn: aStream.
	aStream nextPutAll: ': '.
	self describeContentOn: aStream.
	formatting keysAndValuesDo: [ :key :attribution |
			aStream
				nextPutAll: ', ';
				nextPutAll: key;
				nextPutAll: ' from ';
				print: (attributesBefore at: key ifAbsent: [ nil ]);
				nextPutAll: ' to ';
				print: (attributesAfter at: key ifAbsent: [ nil ]);
				nextPutAll: ' by ';
				nextPutAll: attribution name ]
]

{ #category : 'printing' }
YTextSpan >> describePeopleOn: aStream [

	deletion ifNotNil: [
			aStream
				nextPutAll: ' by ';
				nextPutAll: deletion name ].
	self isAdded ifFalse: [ aStream nextPutAll: ', written' ].
	aStream
		nextPutAll: ' by ';
		nextPutAll: insertion name
]

{ #category : 'accessing' }
YTextSpan >> endClock [

	^ id clock + length
]

{ #category : 'accessing' }
YTextSpan >> formatting [
	"Answer a dictionary from the name of each attribute that changed to a YAttribution. A change is made by who set a mark in the text, or by who removed one."

	^ formatting
]

{ #category : 'accessing' }
YTextSpan >> formatting: aDictionary [

	formatting := aDictionary
]

{ #category : 'joining' }
YTextSpan >> hasSameEvidenceAs: aSpan [

	^ insertion = aSpan insertion and: [
			  deletion = aSpan deletion and: [
				  formatting = aSpan formatting and: [
					  attributesBefore = aSpan attributesBefore and: [ attributesAfter = aSpan attributesAfter ] ] ] ]
]

{ #category : 'accessing' }
YTextSpan >> id [
	"Answer the YId of my first element."

	^ id
]

{ #category : 'initialization' }
YTextSpan >> initialize [

	super initialize.
	formatting := OrderedDictionary new.
	isLost := false
]

{ #category : 'accessing' }
YTextSpan >> insertion [

	^ insertion
]

{ #category : 'accessing' }
YTextSpan >> insertion: anAttribution [

	insertion := anAttribution
]

{ #category : 'testing' }
YTextSpan >> isAdded [

	^ kind = #added
]

{ #category : 'testing' }
YTextSpan >> isChange [

	^ self isKept not or: [ self isFormatted or: [ self isLost ] ]
]

{ #category : 'testing' }
YTextSpan >> isFormatted [
	"Answer whether I am in both texts with another formatting."

	^ formatting isNotEmpty
]

{ #category : 'testing' }
YTextSpan >> isKept [

	^ kind = #kept
]

{ #category : 'testing' }
YTextSpan >> isLost [
	"Answer whether the document threw my content away. It can have been text, an object or formatting."

	^ isLost
]

{ #category : 'initialization' }
YTextSpan >> isLost: aBoolean [

	isLost := aBoolean
]

{ #category : 'testing' }
YTextSpan >> isRemoved [

	^ kind = #removed
]

{ #category : 'testing' }
YTextSpan >> isText [

	^ content isString
]

{ #category : 'joining' }
YTextSpan >> joined: aCollection [
	"Answer a span for me and those in aCollection, which can join me one after the other."

	aCollection ifEmpty: [ ^ self ].
	^ self copy setLength: aCollection last endClock - id clock content: (String streamContents: [ :stream |
				   stream nextPutAll: content.
				   aCollection do: [ :each | stream nextPutAll: each content ] ])
]

{ #category : 'accessing' }
YTextSpan >> kind [

	^ kind
]

{ #category : 'accessing' }
YTextSpan >> length [
	"Answer how many elements I have in the document. A character beyond U+FFFF is two."

	^ length
]

{ #category : 'accessing' }
YTextSpan >> place [
	"Answer where I stand in the text that has me: the older one when I was removed."

	^ self isRemoved
		  ifTrue: [ positionBefore ]
		  ifFalse: [ positionAfter ]
]

{ #category : 'accessing' }
YTextSpan >> positionAfter [

	^ positionAfter
]

{ #category : 'initialization' }
YTextSpan >> positionAfter: anInteger attributes: aDictionary [

	positionAfter := anInteger.
	attributesAfter := aDictionary
]

{ #category : 'accessing' }
YTextSpan >> positionBefore [

	^ positionBefore
]

{ #category : 'initialization' }
YTextSpan >> positionBefore: anInteger attributes: aDictionary [

	positionBefore := anInteger.
	attributesBefore := aDictionary
]

{ #category : 'printing' }
YTextSpan >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	self describeOn: aStream.
	aStream nextPut: $)
]

{ #category : 'initialization' }
YTextSpan >> setKind: aSymbol id: anId length: anInteger content: anObject [

	kind := aSymbol.
	id := anId.
	length := anInteger.
	content := anObject
]

{ #category : 'initialization' }
YTextSpan >> setLength: anInteger content: aString [

	length := anInteger.
	content := aString
]

{ #category : 'accessing' }
YTextSpan >> size [
	"Answer how many characters I take in a text, or nil when that is lost."

	self isLost ifTrue: [ ^ nil ].
	^ self isText
		  ifTrue: [ content size ]
		  ifFalse: [ 1 ]
]
