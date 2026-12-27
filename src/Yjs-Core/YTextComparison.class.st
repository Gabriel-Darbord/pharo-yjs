"
I tell what happened to a YText between two YSnapshots, and who did it as far as the document knows.

```smalltalk
| document text people before |
document := YDocument new isCollecting: false; yourself.
people := YPermanentUserData on: document.
people mapTo: 'user a'.
text := document getText: 'text'.
text add: 'Hello world'.
before := YSnapshot of: document.
text removeFrom: 1 to: 6.
text add: '!'.
(YTextComparison of: text from: before to: (YSnapshot of: document) people: people) report.
""'removed at 1 by user a, written by user a: ''Hello ''
added at 6 by user a: ''!''
'""
```

My `spans` are the whole text in its order, with what was removed at its place. `changes` are those that did not stay as they were. From the spans alone, `deltaBefore` and `deltaAfter` build both texts again.

`limits` tells what cannot be known. The document has to keep what is deleted, with `isCollecting: false`, or the content is lost: only the place, the number of elements and the label of who removed it are left. What came and went between the two revisions is in neither of them, so I do not tell it.
"
Class {
	#name : 'YTextComparison',
	#superclass : 'Object',
	#instVars : [
		'spans',
		'limitsBefore',
		'limitsAfter'
	],
	#category : 'Yjs-Core-History',
	#package : 'Yjs-Core',
	#tag : 'History'
}

{ #category : 'instance creation' }
YTextComparison class >> of: aText from: aSnapshot to: anotherSnapshot people: aPermanentUserData [
	"Compare aText at aSnapshot with what it became at anotherSnapshot. aPermanentUserData tells the labels. It can be nil, and then only the numbers of the clients are known."

	^ (YTextComparisonReader
		   of: aText
		   from: aSnapshot
		   to: anotherSnapshot
		   people: aPermanentUserData) comparison
]

{ #category : 'instance creation' }
YTextComparison class >> of: aText since: aSnapshot people: aPermanentUserData [
	"Compare aText at aSnapshot with what it is now."

	^ self
		  of: aText
		  from: aSnapshot
		  to: (YSnapshot of: aText document)
		  people: aPermanentUserData
]

{ #category : 'instance creation' }
YTextComparison class >> spans: aCollection limitsBefore: beforeLimits limitsAfter: afterLimits [

	^ self new setSpans: aCollection asArray limitsBefore: beforeLimits asArray limitsAfter: afterLimits asArray
]

{ #category : 'accessing' }
YTextComparison >> changes [
	"Answer the spans that did not stay as they were."

	^ spans select: [ :each | each isChange ]
]

{ #category : 'accessing' }
YTextComparison >> changesOf: aString [
	"Answer the changes that are known to be made under this label, from whichever client: what it added, removed or formatted."

	^ self changes select: [ :each |
			  (each isAdded
				   ifTrue: [ { each insertion } ]
				   ifFalse: [ { each deletion } reject: [ :attribution | attribution isNil ] ]) , each formatting values anySatisfy: [
				  :attribution | attribution label = aString ] ]
]

{ #category : 'private' }
YTextComparison >> checkNoLimitsIn: aCollection [

	aCollection ifNotEmpty: [ YError signal: 'The text cannot be built again. ' , aCollection first ]
]

{ #category : 'rebuilding' }
YTextComparison >> deltaAfter [
	"Answer a YDelta with the newer text, made from the spans alone."

	self checkNoLimitsIn: limitsAfter.
	^ self deltaOf: (spans reject: [ :each | each isRemoved ]) attributes: [ :each | each attributesAfter ]
]

{ #category : 'rebuilding' }
YTextComparison >> deltaBefore [
	"Answer a YDelta with the older text, made from the spans alone."

	self checkNoLimitsIn: limitsBefore.
	^ self deltaOf: (spans reject: [ :each | each isAdded ]) attributes: [ :each | each attributesBefore ]
]

{ #category : 'private' }
YTextComparison >> deltaOf: aCollection attributes: aBlock [
	"Text of several people with the same formatting becomes one operation."

	| delta stream attributes |
	delta := YDelta new.
	attributes := OrderedDictionary new.
	stream := WriteStream on: String new.
	aCollection do: [ :each |
			(stream isEmpty or: [ each isText and: [ (aBlock value: each) = attributes ] ]) ifFalse: [
					delta insertElement: stream contents attributes: attributes copy.
					stream := WriteStream on: String new ].
			attributes := aBlock value: each.
			each isText
				ifTrue: [ stream nextPutAll: each content ]
				ifFalse: [ delta insertElement: each content attributes: attributes copy ] ].
	stream isEmpty ifFalse: [ delta insertElement: stream contents attributes: attributes copy ].
	^ delta
]

{ #category : 'testing' }
YTextComparison >> isComplete [
	"Answer whether both texts can be built again."

	^ limitsBefore isEmpty and: [ limitsAfter isEmpty ]
]

{ #category : 'accessing' }
YTextComparison >> limits [
	"Answer a sentence for each thing that cannot be known. The labels that are missing are told by the spans."

	^ (limitsBefore collect: [ :each | 'Older revision: ' , each ]) , (limitsAfter collect: [ :each | 'Newer revision: ' , each ])
]

{ #category : 'printing' }
YTextComparison >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self changes size;
		nextPutAll: ' changes)'
]

{ #category : 'printing' }
YTextComparison >> report [
	"Answer a line for each change and each limit."

	^ String streamContents: [ :stream |
			  self changes do: [ :each |
					  each describeOn: stream.
					  stream cr ].
			  self limits do: [ :each |
					  stream
						  nextPutAll: each;
						  cr ] ]
]

{ #category : 'initialization' }
YTextComparison >> setSpans: anArray limitsBefore: beforeLimits limitsAfter: afterLimits [

	spans := anArray.
	limitsBefore := beforeLimits.
	limitsAfter := afterLimits
]

{ #category : 'accessing' }
YTextComparison >> spans [
	"Answer the YTextSpans of both texts, in their order."

	^ spans
]

{ #category : 'private' }
YTextComparison >> stringOf: aDelta [
	"Leave out the objects, as YText>>string does."

	^ String streamContents: [ :stream |
		  aDelta operations do: [ :each | each content isString ifTrue: [ stream nextPutAll: each content ] ] ]
]

{ #category : 'rebuilding' }
YTextComparison >> textAfter [

	^ self stringOf: self deltaAfter
]

{ #category : 'rebuilding' }
YTextComparison >> textBefore [

	^ self stringOf: self deltaBefore
]
