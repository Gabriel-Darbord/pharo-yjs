"
I am one copy of a document in the judge.
"
Class {
	#name : 'YJudgeNodeCopy',
	#superclass : 'Object',
	#instVars : [
		'judge',
		'index'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YJudgeNodeCopy class >> on: aJudge index: anInteger [

	^ self new
		  setJudge: aJudge index: anInteger;
		  yourself
]

{ #category : 'accessing' }
YJudgeNodeCopy >> do: aString with: aDictionary [

	^ judge call: {
			  ('do' -> 'copy').
			  ('index' -> index).
			  ('message' -> aString).
			  ('with' -> aDictionary) } asDictionary
]

{ #category : 'testing' }
YJudgeNodeCopy >> isTwin [

	^ false
]

{ #category : 'initialization' }
YJudgeNodeCopy >> setJudge: aJudge index: anInteger [

	judge := aJudge.
	index := anInteger
]
