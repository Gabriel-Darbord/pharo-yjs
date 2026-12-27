"
I am a text that several programs edit at the same time, with formatting and with embedded objects.

```smalltalk
| document text |
document := YDocument new.
text := document getText: 'text'.
text insert: 'Hello world' at: 1.
text format: { 'bold' -> true } asDictionary from: 7 to: 11.
text insert: 'big ' at: 7.
text string. ""'Hello big world'""
text asDelta
```

Positions are those of Pharo: characters, from 1. The format counts UTF-16 units instead, in which an emoji takes two. I translate, and nobody else needs to: see YTextPosition>>unitsForNext:. `hasPairs` tells whether there is such a character, because without one both counts are the same.

An embedded object counts as one character. `string` leaves it out.

`pending` holds what was done with me as long as I am in no document, as blocks to be done then. `draft` is a YTextDraft in a document of its own where they are done already, for whoever reads me before.

Reference: `YText.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YText',
	#superclass : 'YType',
	#traits : 'TYAttributed',
	#classTraits : 'TYAttributed classTrait',
	#instVars : [
		'pending',
		'draft'
	],
	#category : 'Yjs-Core-Types',
	#package : 'Yjs-Core',
	#tag : 'Types'
}

{ #category : 'instance creation' }
YText class >> from: aString [
	"Answer a text for a document, with aString in it."

	^ self new
		  insert: aString at: 1;
		  yourself
]

{ #category : 'copying' }
YText >> , aString [

	^ self string , aString
]

{ #category : 'adding' }
YText >> add: anObject [
	"Add a string, a character or another object at the end."

	self insert: anObject at: self size + 1.
	^ anObject
]

{ #category : 'adding' }
YText >> addAll: aCollection [

	aCollection isString ifTrue: [ ^ self add: aCollection ].
	self changeAtOnce: [ aCollection do: [ :each | self add: each ] ].
	^ aCollection
]

{ #category : 'deltas' }
YText >> applyDelta: aDelta [
	"Change me as aDelta says, which counts characters. Text that it inserts has only the attributes that it gives. What it keeps or formats behind the end becomes line ends."

	self applyDelta: aDelta inUnits: false
]

{ #category : 'deltas' }
YText >> applyDelta: aDelta inUnits: aBoolean [

	self checkTypesOf: aDelta.
	self change: [ :text :transaction |
			| position |
			position := YTextPosition startOf: text in: transaction.
			aDelta do: [ :each | each applyAt: position inUnits: aBoolean ] ]
]

{ #category : 'deltas' }
YText >> applyUnitDelta: aDelta [
	"Do the same with a delta that counts UTF-16 units, such as one from a web editor. It must not keep half of a character that takes two units: as in Yjs, that cuts the character in this copy only, and the copies do not become the same again."

	self applyDelta: aDelta inUnits: true
]

{ #category : 'deltas' }
YText >> asDelta [
	"Answer a YDelta that makes an empty text into one like me. It holds my shared types themselves, not copies."

	| delta |
	delta := YDelta new.
	self readable visiblePartsDo: [ :element :given | delta insertElement: element attributes: given ].
	^ delta
]

{ #category : 'history' }
YText >> asDeltaIn: aSnapshot [
	"Answer a YDelta with what I was at the moment of aSnapshot."

	^ self asDeltaIn: aSnapshot since: nil
]

{ #category : 'history' }
YText >> asDeltaIn: aSnapshot since: anotherSnapshot [
	"Answer the same, together with what was removed since anotherSnapshot. An attribute `ychange` tells what was added and removed. When aSnapshot is nil, compare with what I am now."

	^ self asDeltaIn: aSnapshot since: anotherSnapshot changes: [ :kind :id |
			  OrderedDictionary new
				  at: 'type' put: kind asString;
				  yourself ]
]

{ #category : 'history' }
YText >> asDeltaIn: aSnapshot since: anotherSnapshot changes: aBlock [
	"aBlock gets #added or #removed and the YId of the text, and answers a dictionary: the value of the attribute `ychange`."

	^ YTextHistory
		  deltaOf: self
		  in: aSnapshot
		  since: anotherSnapshot
		  changes: aBlock
]

{ #category : 'history' }
YText >> asDeltaIn: aSnapshot since: anotherSnapshot people: aPermanentUserData [
	"Answer the same, and `ychange` has a `user` too: the label that Yjs finds for who added or removed the text. An item that several people removed shows only one of them: see YTextComparison."

	^ self asDeltaIn: aSnapshot since: anotherSnapshot changes: [ :kind :id |
			  OrderedDictionary new
				  at: 'user' put: (kind = #removed
						   ifTrue: [ aPermanentUserData labelOfDeleted: id ]
						   ifFalse: [ aPermanentUserData labelOfClient: id client ]);
				  at: 'type' put: kind asString;
				  yourself ]
]

{ #category : 'converting' }
YText >> asPlainValue [

	^ self string
]

{ #category : 'accessing' }
YText >> at: anInteger [
	"Answer the character or the embedded object there."

	^ self at: anInteger ifAbsent: [ self errorSubscriptBounds: anInteger ]
]

{ #category : 'accessing' }
YText >> at: anInteger ifAbsent: aBlock [

	| rest |
	rest := anInteger.
	rest < 1 ifTrue: [ ^ aBlock value ].
	self readable visibleItemsDo: [ :each |
			rest > each characterLength ifFalse: [
					^ each content isText
						  ifTrue: [ each content string at: rest ]
						  ifFalse: [ each content values at: rest ] ].
			rest := rest - each characterLength ].
	^ aBlock value
]

{ #category : 'attributes' }
YText >> attributeAt: aString put: aValue [

	| key value |
	key := YValue keyFrom: aString.
	value := (YContent for: aValue) lastValue.
	self change: [ :text :transaction | text putContent: (text attributeContentFor: value) at: key in: transaction ].
	^ aValue
]

{ #category : 'private' }
YText >> attributeContentFor: anObject [

	^ anObject asYjsContent
]

{ #category : 'attributes' }
YText >> attributesDo: aBlock [

	self readable keysAndLastValuesDo: aBlock
]

{ #category : 'private' }
YText >> change: aBlock [
	"Evaluate aBlock with me and a transaction. When I am in no document yet, that is done later, and now with the draft."

	document ifNotNil: [ ^ self transact: [ :transaction | aBlock value: self value: transaction ] ].
	draft ifNil: [ draft := YDocument new rootNamed: 'draft' type: YTextDraft ].
	draft change: aBlock.
	pending add: aBlock
]

{ #category : 'changing' }
YText >> changeAtOnce: aBlock [

	document ifNil: aBlock ifNotNil: [ self transact: aBlock ]
]

{ #category : 'changing' }
YText >> changeTo: aString [
	"Make aString my text, and change only the part that is different: the cursors of others stay where they are, and what others write at the same time is kept. An object that is embedded stays if it is not in that part."

	| indexes characters difference |
	indexes := OrderedCollection new.
	characters := WriteStream on: String new.
	self asArray withIndexDo: [ :each :index |
			each isCharacter ifTrue: [
					indexes add: index.
					characters nextPut: each ] ].
	difference := YStringDifference from: characters contents to: aString.
	self changeAtOnce: [
			| place |
			place := indexes at: difference start ifAbsent: [ self size + 1 ].
			difference isAnythingRemoved ifTrue: [ self removeFrom: place to: (indexes at: difference end) ].
			self insert: difference inserted at: place ]
]

{ #category : 'private' }
YText >> checkFrom: first to: last [

	self checkIndex: first limit: self size.
	self checkIndex: last limit: self size
]

{ #category : 'private' }
YText >> checkIndex: anInteger limit: limit [

	(anInteger isInteger and: [ anInteger between: 1 and: limit ]) ifFalse: [ self errorSubscriptBounds: anInteger ]
]

{ #category : 'deltas' }
YText >> checkTypesOf: aDelta [
	"A type that stands somewhere already is refused before anything changes."

	YContent checkPlacesOf: (aDelta operations select: [ :each | each isInsert ] thenCollect: [ :each | each content ])
]

{ #category : 'integration' }
YText >> claimPlacesOfElementsIn: aSet [

	draft ifNotNil: [ draft claimPlacesOfElementsIn: aSet ]
]

{ #category : 'private' }
YText >> contentFor: anObject [
	"Answer the content for one element of me."

	^ anObject asYjsTextContent
]

{ #category : 'copying' }
YText >> copy [
	"Answer a text with the same content that is in no document. The shared types in me are copied too. My attributes are not, as in Yjs."

	| delta |
	delta := YDelta new.
	self readable visiblePartsDo: [ :element :given | delta insertElement: element asYjsCopy attributes: given ].
	^ self copyEmptyType
		  applyDelta: delta;
		  yourself
]

{ #category : 'accessing' }
YText >> copyFrom: first to: last [
	"Answer the characters from first to last as a string. An embedded object there is left out."

	| index |
	last < first ifTrue: [ ^ '' ].
	self checkFrom: first to: last.
	index := 0.
	^ String streamContents: [ :stream |
			  self do: [ :each |
					  index := index + 1.
					  ((index between: first and: last) and: [ each isCharacter ]) ifTrue: [ stream nextPut: each ] ] ]
]

{ #category : 'enumerating' }
YText >> do: aBlock [
	"Evaluate aBlock with each character and each embedded object."

	self readable visibleItemsDo: [ :each |
			(each content isText
				 ifTrue: [ each content string ]
				 ifFalse: [ each content values ]) do: aBlock ]
]

{ #category : 'changing' }
YText >> elementFor: anObject [
	"Answer a copy of what can be inserted, or the shared type. Check it before anything changes."

	| content |
	YContent checkPlacesOf: { anObject }.
	content := anObject asYjsTextContent.
	^ content isText
		  ifTrue: [ content string ]
		  ifFalse: [ content lastValue ]
]

{ #category : 'accessing' }
YText >> first [

	^ self at: 1
]

{ #category : 'changing' }
YText >> format: aDictionary from: first to: last [
	"Give the characters from first to last these attributes. One whose value is nil goes away."

	| attributes |
	last < first ifTrue: [ ^ self ].
	self checkFrom: first to: last.
	attributes := YValue attributesFrom: aDictionary.
	self change: [ :text :transaction |
			| position |
			position := YTextPosition in: text at: (text unitsBefore: first) transaction: transaction.
			position format: (position unitsForNext: last - first + 1) attributes: attributes ]
]

{ #category : 'initialization' }
YText >> initialize [

	super initialize.
	pending := OrderedCollection new.
	markers := YSearchMarkers on: self
]

{ #category : 'changing' }
YText >> insert: anObject at: anInteger [
	"Insert a string, or an object that counts as one character, so that it begins at anInteger. A string takes the formatting of the character before it."

	self insert: anObject at: anInteger attributes: nil
]

{ #category : 'changing' }
YText >> insert: anObject at: anInteger attributes: aDictionary [
	"Insert with these attributes and no others."

	| attributes element |
	self checkIndex: anInteger limit: self size + 1.
	attributes := YValue attributesFrom: aDictionary.
	element := self elementFor: anObject.
	(element isString and: [ element isEmpty ]) ifTrue: [ ^ self ].
	self change: [ :text :transaction |
			text
				insertElement: element
				at: (text unitsBefore: anInteger)
				attributes: attributes
				in: transaction ]
]

{ #category : 'private' }
YText >> insertElement: anObject at: anInteger attributes: aDictionary in: aTransaction [
	"Insert behind the first anInteger units. Without a dictionary, a string takes the attributes of what stands before it."

	| position |
	aDictionary ifNotNil: [
		^ (YTextPosition in: self at: anInteger transaction: aTransaction) insert: anObject attributes: aDictionary ].
	position := YTextPosition near: self at: anInteger transaction: aTransaction.
	position insert: anObject attributes: (anObject isString
			 ifTrue: [ position attributes copy ]
			 ifFalse: [ OrderedDictionary new ])
]

{ #category : 'integration' }
YText >> integrateInto: aDocument item: anItem [

	| changes |
	super integrateInto: aDocument item: anItem.
	changes := pending.
	pending := draft := nil.
	changes do: [ :each | self transact: [ :transaction | each value: self value: transaction ] ]
]

{ #category : 'accessing' }
YText >> last [

	^ self at: self size
]

{ #category : 'observing' }
YText >> noteChange: aChange in: aTransaction [

	super noteChange: aChange in: aTransaction.
	self tellEvent: (YTextEvent target: self change: aChange transaction: aTransaction) in: aTransaction.
	(aTransaction isLocal not and: [ hasFormatting ]) ifTrue: [ aTransaction needFormattingCleanup ]
]

{ #category : 'printing' }
YText >> printOn: aStream [

	super printNameOn: aStream.
	aStream
		nextPut: $(;
		print: self string;
		nextPut: $)
]

{ #category : 'printing' }
YText >> printPlainOn: aStream [

	aStream nextPutAll: self string
]

{ #category : 'private' }
YText >> readable [
	"Answer who knows what I hold."

	^ draft ifNil: [ self ]
]

{ #category : 'removing' }
YText >> remove: anObject ifAbsent: aBlock [

	self shouldNotImplement
]

{ #category : 'removing' }
YText >> removeAll [

	self removeFrom: 1 to: self size
]

{ #category : 'changing' }
YText >> removeAt: anInteger [
	"Remove the character there, and answer it."

	| element |
	element := self at: anInteger.
	self removeFrom: anInteger to: anInteger.
	^ element
]

{ #category : 'attributes' }
YText >> removeAttribute: aString [

	self change: [ :text :transaction | text deleteAt: aString in: transaction ]
]

{ #category : 'changing' }
YText >> removeFrom: first to: last [
	"Remove the characters from first to last."

	last < first ifTrue: [ ^ self ].
	self checkFrom: first to: last.
	self change: [ :text :transaction |
			| position |
			position := YTextPosition near: text at: (text unitsBefore: first) transaction: transaction.
			position delete: (position unitsForNext: last - first + 1) ]
]

{ #category : 'changing' }
YText >> replaceFrom: first to: last with: anObject [
	"Remove some characters and insert others. Everybody sees both at once."

	| element |
	element := self elementFor: anObject.
	self checkIndex: first limit: self size + 1.
	self changeAtOnce: [
			self removeFrom: first to: last.
			self insert: element at: first ]
]

{ #category : 'accessing' }
YText >> size [
	"Answer the number of characters and embedded objects."

	| size |
	draft ifNotNil: [ ^ draft size ].
	hasPairs ifFalse: [ ^ length ].
	size := 0.
	self visibleItemsDo: [ :each | size := size + each characterLength ].
	^ size
]

{ #category : 'accessing' }
YText >> string [
	"Answer the text without the embedded objects."

	^ String streamContents: [ :stream |
		  self readable visibleItemsDo: [ :each | each content isText ifTrue: [ stream nextPutAll: each content string ] ] ]
]

{ #category : 'private' }
YText >> unitsBefore: anInteger [
	"Answer how many UTF-16 units stand before the character at anInteger."

	hasPairs ifFalse: [ ^ anInteger - 1 ].
	^ (YTextPosition startOf: self in: nil) unitsForNext: anInteger - 1
]

{ #category : 'enumerating' }
YText >> visibleOrFormatItemsDo: aBlock [

	self itemsDo: [ :each |
		(each isVisible or: [ each isDeleted not and: [ each content isFormat ] ]) ifTrue: [ aBlock value: each ] ]
]

{ #category : 'enumerating' }
YText >> visiblePartsDo: aBlock [
	"Evaluate aBlock with each piece of text that has the same formatting, and each embedded object, and a dictionary with its attributes."

	| attributes stream flush |
	attributes := OrderedDictionary new.
	stream := WriteStream on: String new.
	flush := [
		         stream isEmpty ifFalse: [
				         aBlock value: stream contents value: attributes copy.
				         stream := WriteStream on: String new ] ].
	self visibleOrFormatItemsDo: [ :each |
			each content isText
				ifTrue: [ stream nextPutAll: each content string ]
				ifFalse: [
						flush value.
						each content isFormat
							ifTrue: [ each content applyTo: attributes ]
							ifFalse: [ aBlock value: each content lastValue value: attributes copy ] ] ].
	flush value
]
