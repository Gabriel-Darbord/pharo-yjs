"
I read the parts of an update, the counterpart of YUpdateEncoder. My subclasses know version 1 and version 2 of the format. The bytes do not say which version they are.

Whoever reads with me gets a YDecodeError for bytes that are not an update.
"
Class {
	#name : 'YUpdateDecoder',
	#superclass : 'Object',
	#instVars : [
		'rest'
	],
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'instance creation' }
YUpdateDecoder class >> on: aByteArray [

	^ self new setReader: (YReader on: aByteArray)
]

{ #category : 'testing' }
YUpdateDecoder >> atEnd [

	^ rest atEnd
]

{ #category : 'reading' }
YUpdateDecoder >> readAny [

	^ rest readAny
]

{ #category : 'reading' }
YUpdateDecoder >> readBytes [

	^ rest readBytes
]

{ #category : 'reading' }
YUpdateDecoder >> readClient [

	self subclassResponsibility
]

{ #category : 'reading deletions' }
YUpdateDecoder >> readDeleteClock [

	self subclassResponsibility
]

{ #category : 'reading deletions' }
YUpdateDecoder >> readDeleteLength [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readInfo [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readJson [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readKey [
	"Read the name of an attribute."

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readLeftId [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readLength [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readName [
	"Read a text and answer its characters."

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readParentIsRoot [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readRightId [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readTypeRef [

	self subclassResponsibility
]

{ #category : 'reading' }
YUpdateDecoder >> readUint [

	^ rest readUint
]

{ #category : 'reading' }
YUpdateDecoder >> readUnits [
	"Read a text and answer its UTF-16 code units."

	self subclassResponsibility
]

{ #category : 'accessing' }
YUpdateDecoder >> remaining [
	"Answer how many bytes are left in the part that both versions share."

	^ rest remaining
]

{ #category : 'reading deletions' }
YUpdateDecoder >> resetDeleteClock [
	"The deletions of another client begin."

	
]

{ #category : 'initialization' }
YUpdateDecoder >> setReader: aReader [

	rest := aReader
]
