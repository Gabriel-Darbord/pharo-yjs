Extension { #name : 'YText' }

{ #category : '*Yjs-Judge' }
YText >> applyPatches: aCollection [
	"Do what one transaction of a `YTrace` did. Each patch is a place, a number of characters to remove there, and the text to insert there."

	document transact: [
			aCollection do: [ :patch |
					| place |
					place := patch first + 1.
					patch second > 0 ifTrue: [ self removeFrom: place to: place + patch second - 1 ].
					patch third ifNotEmpty: [ :string | self insert: string at: place ] ] ]
]

{ #category : '*Yjs-Judge' }
YText >> encodeForJudge: anEncoder [

	^ anEncoder kind: 'text' value: (anEncoder encodeDelta: self asDelta) attributes: self attributes
]
