"
I stand for a root type in an item that was read from an update and has no document yet. An item says what it belongs to with me, with a YId or with the YType itself, and we answer the same messages.
"
Class {
	#name : 'YRootName',
	#superclass : 'Object',
	#instVars : [
		'name'
	],
	#category : 'Yjs-Core-Structs',
	#package : 'Yjs-Core',
	#tag : 'Structs'
}

{ #category : 'instance creation' }
YRootName class >> name: aString [

	^ self new setName: aString
]

{ #category : 'testing' }
YRootName >> canBeKnownTo: aClient at: aClock [

	^ true
]

{ #category : 'accessing' }
YRootName >> knownTypeIn: aDocument [
	"Answer the type that I name, or nil when it is not in aDocument yet."

	^ aDocument roots at: name ifAbsent: [ nil ]
]

{ #category : 'integration' }
YRootName >> missingClientFor: anItem in: aStore [

	^ nil
]

{ #category : 'accessing' }
YRootName >> name [

	^ name
]

{ #category : 'integration' }
YRootName >> rootIn: aDocument [
	"Answer the type that I name. It becomes a root of aDocument if it is not one yet."

	^ aDocument rootNamed: name
]

{ #category : 'initialization' }
YRootName >> setName: aString [

	name := aString
]

{ #category : 'integration' }
YRootName >> typeIn: aStore [

	self shouldNotImplement
]

{ #category : 'writing' }
YRootName >> writeParentOn: anEncoder [

	anEncoder
		writeParentIsRoot: true;
		writeName: name
]
