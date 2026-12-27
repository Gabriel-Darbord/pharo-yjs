"
I am a copy in Pharo and one in the judge with the same client number, which do the same. After each step I check that both sent the same bytes and told their observers the same.
"
Class {
	#name : 'YJudgeTwinCopy',
	#superclass : 'Object',
	#instVars : [
		'here',
		'there'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YJudgeTwinCopy class >> here: aCopy there: anotherCopy [

	^ self new
		  setHere: aCopy there: anotherCopy;
		  yourself
]

{ #category : 'accessing' }
YJudgeTwinCopy >> do: aString with: aDictionary [

	| result |
	result := here do: aString with: aDictionary.
	YJudgeDifference check: result against: (there do: aString with: aDictionary) for: aString.
	^ result
]

{ #category : 'accessing' }
YJudgeTwinCopy >> here [

	^ here
]

{ #category : 'testing' }
YJudgeTwinCopy >> isTwin [

	^ true
]

{ #category : 'initialization' }
YJudgeTwinCopy >> setHere: aCopy there: anotherCopy [

	here := aCopy.
	there := anotherCopy
]

{ #category : 'accessing' }
YJudgeTwinCopy >> there [

	^ there
]
