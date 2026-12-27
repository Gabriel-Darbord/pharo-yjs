"
I am what a YItem carries. My subclasses are the kinds of content that the format knows, and `ref` is their number there.

A content that can hold several elements is cut and joined as the document changes, see splitAt: and mergeWith:.
"
Class {
	#name : 'YContent',
	#superclass : 'Object',
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContent class >> allFor: aCollection [
	"Answer the contents that hold the elements of aCollection. Values that follow each other share one."

	| contents |
	self checkPlacesOf: aCollection.
	contents := OrderedCollection new.
	aCollection do: [ :each |
			| content |
			content := each asYjsContent.
			(contents isNotEmpty and: [ contents last canMergeWith: content ])
				ifTrue: [ contents last mergeWith: content ]
				ifFalse: [ contents add: content ] ].
	^ contents
]

{ #category : 'instance creation' }
YContent class >> checkPlacesOf: aCollection [
	"A shared type or a document can stand in one place only. Refuse the elements of aCollection when one is given twice, also deep inside of others, before anything changes."

	| places |
	places := IdentitySet new.
	aCollection do: [ :each | each claimYjsPlaceIn: places ]
]

{ #category : 'converting' }
YContent class >> for: anObject [
	"Answer the content that holds anObject as one element."

	self checkPlacesOf: { anObject }.
	^ anObject asYjsContent
]

{ #category : 'reading' }
YContent class >> readFrom: aDecoder ref: aNumber [
	"Read the content of an item. aNumber tells its kind."

	aNumber = 4 ifTrue: [ ^ YContentString units: aDecoder readUnits ].
	aNumber = 8 ifTrue: [ ^ YContentAny readFrom: aDecoder ].
	aNumber = 1 ifTrue: [ ^ YContentDeleted length: aDecoder readLength ].
	aNumber = 6 ifTrue: [ ^ YContentFormat key: aDecoder readKey value: aDecoder readJson ].
	aNumber = 7 ifTrue: [ ^ YContentType type: (YType readFrom: aDecoder) ].
	aNumber = 5 ifTrue: [ ^ YContentEmbed value: aDecoder readJson ].
	aNumber = 3 ifTrue: [ ^ YContentBinary bytes: aDecoder readBytes ].
	aNumber = 2 ifTrue: [ ^ YContentJson readFrom: aDecoder ].
	aNumber = 9 ifTrue: [ ^ YContentDocument readFrom: aDecoder ].
	YDecodeError signal: 'Unknown kind of content: ' , aNumber printString
]

{ #category : 'joining' }
YContent >> canMergeWith: aContent [
	"Answer whether I can take over the elements of aContent, which follows me."

	^ self class == aContent class and: [ self isMergeable ]
]

{ #category : 'accessing' }
YContent >> characterLength [
	"Answer my length as Pharo counts it. Only a text counts in two ways."

	^ self length
]

{ #category : 'accessing' }
YContent >> charactersForUnits: anInteger [
	"Answer how many characters my first anInteger units are. Only a text counts in two ways."

	^ anInteger
]

{ #category : 'integration' }
YContent >> collectIn: aStore [
	"The item that carries me was deleted, and nobody needs its content any more."

	
]

{ #category : 'testing' }
YContent >> cutsPairAt: anInteger [
	"Answer whether splitAt: with this number cuts a character in two halves."

	^ false
]

{ #category : 'integration' }
YContent >> deleteIn: aTransaction [
	"The item that carries me was deleted."

	
]

{ #category : 'integration' }
YContent >> integrateItem: anItem in: aTransaction [
	"The item that carries me became part of the document."

	
]

{ #category : 'testing' }
YContent >> isCollected [
	"Answer whether only my length is left."

	^ false
]

{ #category : 'testing' }
YContent >> isCountable [
	"Answer whether my elements count in the length of the type."

	^ true
]

{ #category : 'testing' }
YContent >> isDocument [
	"Answer whether I hold another document."

	^ false
]

{ #category : 'testing' }
YContent >> isFormat [

	^ false
]

{ #category : 'joining' }
YContent >> isMergeable [
	"Answer whether I can hold more than one element."

	^ false
]

{ #category : 'testing' }
YContent >> isText [

	^ false
]

{ #category : 'accessing' }
YContent >> lastValue [
	"Answer my last element. Something without elements, such as a formatting mark, can stand as the value of a key when a strange program writes it there. JavaScript reads `undefined` then."

	^ self values ifEmpty: [ YUndefined default ] ifNotEmpty: [ :values | values last ]
]

{ #category : 'accessing' }
YContent >> length [
	"Answer how many elements I hold."

	^ 1
]

{ #category : 'joining' }
YContent >> mergeWith: aContent [
	"Take over the elements of aContent. Ask canMergeWith: first."

	self shouldNotImplement
]

{ #category : 'obfuscating' }
YContent >> obfuscateWith: anObfuscator [
	"Put something in the place of my content that tells nothing about it."

	
]

{ #category : 'accessing' }
YContent >> ref [
	"Answer the number of my kind in the format."

	self subclassResponsibility
]

{ #category : 'accessing' }
YContent >> singleton [
	"Answer the shared type or the document that I hold, which can stand in one place only, or nil."

	^ self type
]

{ #category : 'joining' }
YContent >> splitAt: anInteger [
	"Keep my first anInteger elements, and answer a content with the others. A content of one element is never cut."

	self shouldNotImplement
]

{ #category : 'accessing' }
YContent >> type [
	"Answer the shared type that I hold, or nil."

	^ nil
]

{ #category : 'accessing' }
YContent >> values [
	"Answer my elements."

	self subclassResponsibility
]

{ #category : 'writing' }
YContent >> writeOn: anEncoder from: offset [
	"Write my elements but the first offset ones."

	self subclassResponsibility
]
