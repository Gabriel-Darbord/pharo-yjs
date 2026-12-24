"
I write what a shared type or a value holds, in the way of `encode` in `judge/values.mjs`: kinds that JSON does not know are named, and dictionaries are sorted. Two copies hold the same when my texts are equal.
"
Class {
	#name : 'YJudgeEncoder',
	#superclass : 'YJsonWriter',
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'encoding' }
YJudgeEncoder class >> encode: anObject [
	"Answer the text for anObject."

	^ YJsonWriter stringFrom: (self new encode: anObject)
]

{ #category : 'encoding' }
YJudgeEncoder >> encode: anObject [
	"Answer what the judge would answer, as arrays and dictionaries."

	^ anObject acceptYjsVisitor: self
]

{ #category : 'encoding' }
YJudgeEncoder >> encodeDelta: aDelta [

	^ aDelta operations collect: [ :each |
			  each hasAttributes
				  ifTrue: [
						  {
							  each name.
							  (self encode: each amount).
							  (self encodeEntries: each attributes) } ]
				  ifFalse: [
						  {
							  each name.
							  (self encode: each amount) } ] ]
]

{ #category : 'encoding' }
YJudgeEncoder >> encodeEntries: aDictionary [

	^ (aDictionary associations sort: [ :a :b | a key < b key ]) asArray collect: [ :each |
			  {
				  each key.
				  (self encode: each value) } ]
]

{ #category : 'encoding' }
YJudgeEncoder >> kind: aString name: aName value: anObject [

	^ OrderedDictionary new
		  at: '$' put: aString;
		  at: 'name' put: aName;
		  at: 'v' put: anObject;
		  yourself
]

{ #category : 'encoding' }
YJudgeEncoder >> kind: aString value: anObject [

	^ OrderedDictionary new
		  at: '$' put: aString;
		  at: 'v' put: anObject;
		  yourself
]

{ #category : 'encoding' }
YJudgeEncoder >> kind: aString value: anObject attributes: aDictionary [

	^ (self kind: aString value: anObject)
		  at: 'a' put: (self encodeEntries: aDictionary);
		  yourself
]

{ #category : 'visiting' }
YJudgeEncoder >> visitArray: aCollection [

	^ aCollection asArray collect: [ :each | self encode: each ]
]

{ #category : 'visiting' }
YJudgeEncoder >> visitBigInt: anInteger [

	^ self kind: 'bigint' value: anInteger printString
]

{ #category : 'visiting' }
YJudgeEncoder >> visitBoolean: aBoolean [

	^ aBoolean
]

{ #category : 'visiting' }
YJudgeEncoder >> visitBytes: aByteArray [

	^ self kind: 'bytes' value: (aByteArray base64Encoded copyWithout: Character cr)
]

{ #category : 'visiting' }
YJudgeEncoder >> visitDictionary: aDictionary [

	^ self kind: 'object' value: (self encodeEntries: aDictionary)
]

{ #category : 'visiting' }
YJudgeEncoder >> visitFloat: aFloat [

	(aFloat isFinite and: [ aFloat ~= 0.0 ]) ifTrue: [ ^ aFloat ].
	^ self kind: 'float' value: (aFloat = 0.0
			   ifTrue: [ '-0' ]
			   ifFalse: [ YValue textOf: aFloat ])
]

{ #category : 'visiting' }
YJudgeEncoder >> visitInteger: anInteger [

	^ anInteger abs > YValue maximumSafeInteger
		  ifTrue: [ self visitBigInt: anInteger ]
		  ifFalse: [ anInteger ]
]

{ #category : 'visiting' }
YJudgeEncoder >> visitNil [

	^ nil
]

{ #category : 'visiting' }
YJudgeEncoder >> visitOther: anObject [

	^ anObject encodeForJudge: self
]

{ #category : 'visiting' }
YJudgeEncoder >> visitString: aString [

	^ aString
]

{ #category : 'visiting' }
YJudgeEncoder >> visitUndefined: anObject [

	^ OrderedDictionary new
		  at: '$' put: 'undefined';
		  yourself
]
