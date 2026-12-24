"
I make an update that has the same structure as another one and nothing of its texts and values. Send that to somebody who should find a problem in a document, but not read it.

What stays as it is: the names of the root types, the numbers of the clients, and how much each of them wrote and deleted, and where. Do not send it when a name or this history must stay secret.

```smalltalk
| document |
document := YDocument new.
(document getText: 'text') add: 'secret'.
YUpdateObfuscator new obfuscate: document asUpdate
```

Reference: `updates.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateObfuscator',
	#superclass : 'Object',
	#instVars : [
		'count',
		'keys',
		'nodeNames',
		'formatKeys',
		'formatValues',
		'hidesFormatting',
		'hidesDocuments',
		'hidesNodeNames'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'accessing' }
YUpdateObfuscator >> count [
	"Answer the number of the item that I am at."

	^ count
]

{ #category : 'private' }
YUpdateObfuscator >> countItem [

	count := count + 1
]

{ #category : 'private' }
YUpdateObfuscator >> formatKeyFor: aString [

	^ formatKeys at: aString ifAbsentPut: [ count printString ]
]

{ #category : 'private' }
YUpdateObfuscator >> formatValueFor: aValue [
	"The end of a formatting stays one. Two dictionaries are never the same one, as in JavaScript."

	aValue ifNil: [ ^ nil ].
	(aValue isCollection and: [ aValue isString not ]) ifTrue: [ ^ self newFormatValue ].
	^ formatValues at: aValue ifAbsentPut: [ self newFormatValue ]
]

{ #category : 'accessing' }
YUpdateObfuscator >> hidesDocuments [

	^ hidesDocuments
]

{ #category : 'accessing' }
YUpdateObfuscator >> hidesDocuments: aBoolean [
	"Tell whether to hide the names and the options of documents in the document."

	hidesDocuments := aBoolean
]

{ #category : 'accessing' }
YUpdateObfuscator >> hidesFormatting [

	^ hidesFormatting
]

{ #category : 'accessing' }
YUpdateObfuscator >> hidesFormatting: aBoolean [

	hidesFormatting := aBoolean
]

{ #category : 'accessing' }
YUpdateObfuscator >> hidesNodeNames [

	^ hidesNodeNames
]

{ #category : 'accessing' }
YUpdateObfuscator >> hidesNodeNames: aBoolean [
	"Tell whether to hide the names of XML elements."

	hidesNodeNames := aBoolean
]

{ #category : 'initialization' }
YUpdateObfuscator >> initialize [

	super initialize.
	hidesFormatting := hidesDocuments := hidesNodeNames := true
]

{ #category : 'private' }
YUpdateObfuscator >> keyFor: aString [

	^ keys at: aString ifAbsentPut: [ count printString ]
]

{ #category : 'private' }
YUpdateObfuscator >> newFormatValue [

	^ OrderedDictionary new
		  at: 'i' put: count;
		  yourself
]

{ #category : 'private' }
YUpdateObfuscator >> nodeNameFor: aString kind: aKind [

	^ nodeNames at: aString ifAbsentPut: [ String streamContents: [ :stream | stream << aKind << '-' << count printString ] ]
]

{ #category : 'obfuscating' }
YUpdateObfuscator >> obfuscate: aByteArray [
	"aByteArray is an update in version 1 of the format, and so is the answer."

	^ (self obfuscateUpdate: (YUpdate fromBytes: aByteArray)) asBytes
]

{ #category : 'private' }
YUpdateObfuscator >> obfuscateUpdate: anUpdate [

	count := 0.
	keys := Dictionary new.
	nodeNames := Dictionary new.
	formatKeys := Dictionary new.
	formatValues := Dictionary new.
	anUpdate structs do: [ :each | each obfuscateWith: self ].
	^ anUpdate
]

{ #category : 'obfuscating' }
YUpdateObfuscator >> obfuscateV2: aByteArray [

	^ (self obfuscateUpdate: (YUpdate fromBytesV2: aByteArray)) asBytesV2
]
