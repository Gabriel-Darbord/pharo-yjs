"
I hold a document inside another one. Only its name and a few options are written, not what is in it.
"
Class {
	#name : 'YContentDocument',
	#superclass : 'YContent',
	#instVars : [
		'document',
		'options'
	],
	#category : 'Yjs-Core-Contents',
	#package : 'Yjs-Core',
	#tag : 'Contents'
}

{ #category : 'instance creation' }
YContentDocument class >> document: aDocument [

	^ self new setDocument: aDocument options: aDocument options
]

{ #category : 'instance creation' }
YContentDocument class >> readFrom: aDecoder [

	| guid options |
	guid := aDecoder readName.
	options := aDecoder readAny.
	options isDictionary ifFalse: [ YDecodeError signal: 'The options of a document are missing' ].
	^ self document: (YDocument guid: guid options: options)
]

{ #category : 'integration' }
YContentDocument >> deleteIn: aTransaction [

	aTransaction removeSubdocument: document
]

{ #category : 'accessing' }
YContentDocument >> document [

	^ document
]

{ #category : 'integration' }
YContentDocument >> integrateItem: anItem in: aTransaction [

	document item: anItem.
	aTransaction addSubdocument: document
]

{ #category : 'testing' }
YContentDocument >> isDocument [

	^ true
]

{ #category : 'accessing' }
YContentDocument >> newDocument [

	^ YDocument guid: document guid options: options
]

{ #category : 'obfuscating' }
YContentDocument >> obfuscateWith: anObfuscator [

	anObfuscator hidesDocuments ifFalse: [ ^ self ].
	document guid: anObfuscator count printString.
	options := OrderedDictionary new
]

{ #category : 'copying' }
YContentDocument >> postCopy [

	super postCopy.
	document := self newDocument
]

{ #category : 'accessing' }
YContentDocument >> ref [

	^ 9
]

{ #category : 'integration' }
YContentDocument >> renewDocument [
	"My document was destroyed. Hold a new one with the same name in its place, and answer it."

	document := self newDocument.
	document shouldLoad: false.
	^ document
]

{ #category : 'initialization' }
YContentDocument >> setDocument: aDocument options: aDictionary [

	document := aDocument.
	options := aDictionary
]

{ #category : 'accessing' }
YContentDocument >> singleton [

	^ document
]

{ #category : 'accessing' }
YContentDocument >> values [

	^ { document }
]

{ #category : 'writing' }
YContentDocument >> writeOn: anEncoder from: offset [

	anEncoder
		writeName: document guid;
		writeAny: options
]
