"
I give random numbers that depend on nothing but the seed, so that a program of the judge is the same in every version of Pharo.
"
Class {
	#name : 'YJudgeRandom',
	#superclass : 'Object',
	#instVars : [
		'state'
	],
	#category : 'Yjs-Judge',
	#package : 'Yjs-Judge'
}

{ #category : 'instance creation' }
YJudgeRandom class >> seed: anInteger [

	^ self new seed: anInteger
]

{ #category : 'accessing' }
YJudgeRandom >> below: anInteger [
	"Answer a number from 0 up to the one before anInteger."

	^ (self next bitShift: -4) \\ anInteger
]

{ #category : 'accessing' }
YJudgeRandom >> chance: percent [

	^ (self below: 100) < percent
]

{ #category : 'accessing' }
YJudgeRandom >> next [
	"Answer a number of 32 bits, by the xorshift of George Marsaglia."

	state = 0 ifTrue: [ state := 1 ].
	state := state bitXor: ((state bitShift: 13) bitAnd: 16rFFFFFFFF).
	state := state bitXor: (state bitShift: -17).
	^ state := state bitXor: ((state bitShift: 5) bitAnd: 16rFFFFFFFF)
]

{ #category : 'accessing' }
YJudgeRandom >> oneOf: aCollection [

	^ aCollection at: (self below: aCollection size) + 1
]

{ #category : 'initialization' }
YJudgeRandom >> seed: anInteger [

	state := anInteger + 1 * 16r9E3779B1 bitAnd: 16rFFFFFFFF.
	10 timesRepeat: [ self next ]
]
