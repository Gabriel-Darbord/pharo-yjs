"
I read version 1 of the format. See YUpdateEncoderV1.

Reference: `UpdateDecoder.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateDecoderV1',
	#superclass : 'YUpdateDecoder',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'reading' }
YUpdateDecoderV1 >> readClient [

	^ rest readUint
]

{ #category : 'reading deletions' }
YUpdateDecoderV1 >> readDeleteClock [

	^ rest readUint
]

{ #category : 'reading deletions' }
YUpdateDecoderV1 >> readDeleteLength [

	^ rest readUint
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readInfo [

	^ rest readByte
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readJson [

	^ YJsonReader valueFrom: rest readString
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readKey [

	^ rest readString
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readLeftId [

	^ rest readId
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readLength [

	^ rest readUint
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readName [

	^ rest readString
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readParentIsRoot [

	^ rest readUint = 1
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readRightId [

	^ rest readId
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readTypeRef [

	^ rest readUint
]

{ #category : 'reading' }
YUpdateDecoderV1 >> readUnits [

	^ rest readUnits
]
