"
I write version 1 of the format, the one that the providers of Yjs use: all the parts one after the other. Attributes and embedded objects are JSON.

Reference: `UpdateEncoder.js` of Yjs 13.6.33 (MIT licence, Kevin Jahns).
"
Class {
	#name : 'YUpdateEncoderV1',
	#superclass : 'YUpdateEncoder',
	#category : 'Yjs-Core-Encoding',
	#package : 'Yjs-Core',
	#tag : 'Encoding'
}

{ #category : 'accessing' }
YUpdateEncoderV1 class >> decoderClass [

	^ YUpdateDecoderV1
]

{ #category : 'accessing' }
YUpdateEncoderV1 >> contents [

	^ rest contents
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeClient: anInteger [

	rest writeUint: anInteger
]

{ #category : 'writing deletions' }
YUpdateEncoderV1 >> writeDeleteClock: aClock length: aLength [

	rest
		writeUint: aClock;
		writeUint: aLength
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeInfo: aByte [

	rest writeByte: aByte
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeJson: aValue [

	rest writeString: (YJsonWriter stringFrom: aValue)
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeKey: aString [

	rest writeString: aString
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeLeftId: anId [

	rest writeId: anId
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeLength: anInteger [

	rest writeUint: anInteger
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeParentIsRoot: aBoolean [

	rest writeByte: (aBoolean
			 ifTrue: [ 1 ]
			 ifFalse: [ 0 ])
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeRightId: anId [

	rest writeId: anId
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeTypeRef: anInteger [

	rest writeUint: anInteger
]

{ #category : 'writing' }
YUpdateEncoderV1 >> writeUnits: units [

	rest writeString: units
]
